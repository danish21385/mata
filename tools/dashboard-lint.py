import glob
import json
import os
import re


def evaluate_rules(dashboard: dict):
  """Evaluate rules

  Args:
      doc (dict): decoded json dashboard
  """

  if "id" in dashboard:
    fail("Remove the key 'id'")

  if "uid" not in dashboard:
    fail("Dashboards require a 'uid' field")

  elif re.match("^([A-Z][a-z]+)+$", dashboard["uid"]) is None:
    fail("'uid' field should be in CamelCase: " + dashboard["uid"])


# Number of problems found
fail_count=0
name=""

def fail(msg):
  global fail_count
  print(f"In {name}, check failed: {msg}")
  fail_count = fail_count + 1

files = glob.glob("tools/grafana/dashboards/**/*.json")
for dashboard_file in files:

  name = os.path.basename(dashboard_file)
  with open(dashboard_file, encoding="utf8", mode="rt") as f:
    doc = json.load(f)
    evaluate_rules(doc)

if fail_count > 0:
  print("Lint Failed")
  exit(1)
else:
  print("Okay")