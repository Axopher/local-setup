from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]

FILES = [
    "compose/base.yaml",
    "compose/aws.yaml",
    "compose/db.yaml",
    "compose/app.yaml",
    "compose/ai.yaml",
    "compose/etl.yaml",
]

parts = []

base_content = (ROOT / FILES[0]).read_text().rstrip()
parts.append(f"# ===== {FILES[0]} =====")
parts.append(base_content)

parts.append("\nservices:")

for file in FILES[1:]:
    content = (ROOT / file).read_text()
    lines = content.splitlines(keepends=True)
    body_lines = [l for l in lines if not l.rstrip() == "services:"]
    parts.append(f"\n  # ===== {file} =====")
    parts.append("".join(body_lines).rstrip())

final = "\n".join(parts) + "\n"

output_file = ROOT / "init/.runtime/stack.yaml"
output_file.parent.mkdir(exist_ok=True)
output_file.write_text(final)

print(f"generated {output_file}")
