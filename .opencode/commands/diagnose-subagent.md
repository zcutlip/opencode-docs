---
description: Diagnose subagent issues using session analysis tools
---

## Problem Description

$ARGUMENTS

## Steps

1. If you need clarification on what problem you're diagnosing use the question tool
2. Use `session_search` to find relevant sessions matching the problem description above
3. Use `session_info` on the most relevant session(s) to get metadata (agents used, date range, message count)
4. Use `session_read` to examine the session messages, focusing on subagent invocations and their results
5. Identify what went wrong — look for errors, unexpected tool usage, failed invocations, or behavior that doesn't match expectations
6. Incident report: Explain root cause. Suggest a fix or workaround if possible


If looking for tool call failures, you can't rely on session_search. You must
read through all known subagent session.
Find subagents whose tool call result is an arror contain any of:
  - 'rejected'
  - 'prevents you'
  - user feedback text
...and tell me which tool, which agent, and what the rejection said.
