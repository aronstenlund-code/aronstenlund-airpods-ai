"""Prints the `run` block of one step in a workflow file, so kevin-release.yml runs Deploy backend's own deploy and
smoke test word for word (one list of functions, in deploy-backend.yml). Usage: python3 step.py <workflow.yml> "<step name>"
Exits 1 if the step is missing or has no run block (the release then stops)."""
import sys
import yaml

path, name = sys.argv[1], sys.argv[2]
wf = yaml.safe_load(open(path, encoding="utf-8"))
for job in (wf.get("jobs") or {}).values():
    for step in job.get("steps") or []:
        if step.get("name") == name and isinstance(step.get("run"), str):
            print(step["run"])
            sys.exit(0)
print(f"no step '{name}' with a run block in {path}", file=sys.stderr)
sys.exit(1)
