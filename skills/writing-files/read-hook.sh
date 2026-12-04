#!/usr/bin/env bash
# PostToolUse hook on Read: when the file just read is an Org writing file, one with a #+WRITING: line before its
# first heading, tells the agent to load the writing-files skill. It only adds context and never blocks a tool call.
file=$(jq -r '.tool_input.file_path // empty')
[[ $file == *.org && -f $file ]] || exit 0
sed '/^\*\+ /q' "$file" | grep -qi '^#+writing:' || exit 0
jq -n '{hookSpecificOutput: {hookEventName: "PostToolUse",
  additionalContext: "This is a writing file: load the writing-files skill before editing it."}}'
