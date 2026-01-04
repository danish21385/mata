#!/usr/bin/env python3
"""
  Accepts a number of KEY=VALUE environment variable definitions and outputs
  them in an order that guarantees dependency variables appear before dependant
  variables.
"""

import sys
import re

DEP = ' -> '

# Matches all env variables interpolated into an env variable value
pattern = r'(?<=\$)[a-zA-Z_][a-zA-Z0-9_]*|(?<=\${)[a-zA-Z_][a-zA-Z0-9_]*'

# Function to find dependencies recursively
def find_dependencies(key, variables, printed_vars, processing_vars):
  if key not in variables:
    msg = f'Error: Variable "{key}" not found in definitions. ' \
          f'This might be a bug. Please report with the DevOps team'
    sys.stderr.write(f'{msg}\n')
    sys.exit(1)
  if key in processing_vars:
    msg = f'Error: circular dependency detected: ' \
          f'{DEP.join(processing_vars)}{DEP}{processing_vars[0]}'
    sys.stderr.write(f'{msg}\n')
    sys.exit(1)

  processing_vars.append(key) # Circular Dependency Detection START
  value = variables[key]
  dependencies = re.findall(pattern, value)
  for dep in dependencies:
    find_dependencies(dep, variables, printed_vars, processing_vars)
  processing_vars.remove(key) # Circular Dependency Detection END

  if key not in printed_vars:
    print(f'{key}={value}')
    printed_vars.add(key)

def sortenv():
  # Parse the environment variable definitions from command line arguments
  env_definitions = [line.rstrip() for line in sys.stdin.readlines()]

  # Create a dictionary to store the variable definitions
  variables = {}

  # Parse and store the variable definitions in the dictionary
  for definition in env_definitions:
    key, value = definition.split('=', 1)
    variables[key] = value

  # Tracks printed variables to avoid printing duplicates
  printed_vars = set()

  # Tracks variables being processed recursively to spot circular dependencies
  processing_vars = []

  # Iterate through the variables and find their dependencies
  for key, value in variables.items():
    find_dependencies(key, variables, printed_vars, processing_vars)

if __name__ == '__main__':
  sortenv()
