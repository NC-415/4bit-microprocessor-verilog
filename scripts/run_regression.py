import re
import shutil
import subprocess
import sys
from pathlib import Path


def resolve_tool(tool_name: str) -> str:
    """Locate Vivado CLI tools on Windows (.bat) or Linux."""
    path = shutil.which(tool_name)
    if not path:
        print(f"[ERROR] '{tool_name}' not found in PATH.")
        print("        Run Vivado's settings64.bat (Windows) or settings64.sh (Linux) first.")
        sys.exit(1)
    return path


def run_step(step_name: str, cmd: list[str], cwd: Path) -> subprocess.CompletedProcess:
    """Execute a simulator CLI step and fail fast on non-zero exit."""
    print(f"--> Running {step_name}...")
    result = subprocess.run(
        cmd,
        cwd=cwd,
        stdout=subprocess.PIPE,
        stderr=subprocess.STDOUT,
        text=True,
    )
    if result.returncode != 0:
        print(f"[FAIL] {step_name} failed (exit code {result.returncode}):")
        print(result.stdout)
        sys.exit(1)
    return result


def parse_sim_log(log_path: Path) -> dict:
    """Parse xsim log for PASS/FAIL tags and tool errors."""
    text = log_path.read_text(encoding="utf-8", errors="replace")

    passes = re.findall(r"\[PASS\].*", text)
    fails = re.findall(r"\[FAIL\].*", text)
    tool_errors = re.findall(r"^(?:ERROR|FATAL_ERROR):.*", text, flags=re.MULTILINE)
    cycle_match = re.search(r"ALL TESTS PASSED \((\d+) cycles", text)

    return {
        "passes": passes,
        "fails": fails,
        "tool_errors": tool_errors,
        "cycles": cycle_match.group(1) if cycle_match else "N/A",
    }


def main() -> None:
    repo_root = Path(__file__).resolve().parent.parent
    rtl_dir = repo_root / "rtl"
    tb_file = repo_root / "tb" / "tb_cpu.sv"
    sim_dir = repo_root / "sim"
    sim_dir.mkdir(exist_ok=True)

    xvlog = resolve_tool("xvlog")
    xelab = resolve_tool("xelab")
    xsim = resolve_tool("xsim")

    rtl_files = sorted(str(p) for p in rtl_dir.glob("*.v"))
    if not rtl_files:
        print(f"[ERROR] No Verilog files found in {rtl_dir}")
        sys.exit(1)

    print("============================================================")
    print("  4-Bit Microprocessor Automated Regression (Vivado XSim)   ")
    print("============================================================")

    # 1. Compile Verilog RTL & SystemVerilog Testbench
    run_step("Compile RTL (xvlog)", [xvlog, *rtl_files], cwd=sim_dir)
    run_step("Compile Testbench (xvlog --sv)", [xvlog, "--sv", str(tb_file)], cwd=sim_dir)

    # 2. Elaborate Design Snapshot
    run_step(
        "Elaborate (xelab)",
        [xelab, "-debug", "typical", "-top", "tb_cpu", "-snapshot", "cpu_sim"],
        cwd=sim_dir,
    )

    # 3. Run Batch Simulation (-R runs 'run -all' and exits)
    sim_log = sim_dir / "sim.log"
    run_step(
        "Simulate (xsim)",
        [xsim, "cpu_sim", "-R", "-log", str(sim_log)],
        cwd=sim_dir,
    )

    # 4. Automated Log Triage
    summary = parse_sim_log(sim_log)
    status = "PASS" if (not summary["fails"] and not summary["tool_errors"] and summary["passes"]) else "FAIL"

    print("\n-------------------- REGRESSION SUMMARY --------------------")
    print(f"  Testbench   : tb_cpu.sv")
    print(f"  Status      : {status}")
    print(f"  Cycles      : {summary['cycles']}")
    print(f"  Checks Pass : {len(summary['passes'])}")
    print(f"  Checks Fail : {len(summary['fails'])}")
    print(f"  Tool Errors : {len(summary['tool_errors'])}")
    print(f"  Log File    : {sim_log}")
    print("------------------------------------------------------------")

    if status == "FAIL":
        for line in summary["fails"] + summary["tool_errors"]:
            print(f"  -> {line}")
        sys.exit(1)

    sys.exit(0)


if __name__ == "__main__":
    main()
