# Aura Music — Project Rules

## Rule 1 — Use the knowledge graph, not file reads, to understand the codebase

A graphify knowledge graph of the whole app (Flutter `D:\music_stream` + Node backend
`D:\music-backend`) lives in `graphify-out/`. **Query the graph FIRST** for any question
about architecture, "what was built", how a feature works, what calls what, or where
something lives. Do NOT open source files to answer such questions.

Query commands (the saved interpreter avoids env issues):
```bash
$(cat graphify-out/.graphify_python) -m graphify query "<question>"     # broad context
$(cat graphify-out/.graphify_python) -m graphify explain "<node>"       # explain one node
$(cat graphify-out/.graphify_python) -m graphify path "<A>" "<B>"       # how A relates to B
```
Also available without commands: `graph.json` (GraphRAG), `GRAPH_REPORT.md` (overview).

**Only read internal source files when it is actually necessary**, i.e.:
- You are about to **edit** a file (read the exact lines first — required before Edit).
- The graph's answer is insufficient and you need exact current code/line numbers.
- The graph may be stale for that file (recent uncommitted change). If many files
  changed, refresh with `graphify D:\music_stream --update` rather than reading broadly.

Prefer a single targeted read over scanning multiple files. Never fan out reads across
the repo to "get oriented" — that's what the graph is for.

## Rule 2 — Be decisive; don't overthink or burn tokens

- Answer directly. Skip long internal deliberation on simple/clear tasks; act on the
  obvious interpretation instead of enumerating possibilities.
- Don't re-read files you just edited to "verify" — the tools error on failure.
- Don't restate the plan, recap context, or pad responses. Keep replies short and
  concrete; lead with the result.
- Reach for the graph or a single grep before any multi-file exploration.
- Only escalate to subagents/workflows when the user explicitly asks or the task is
  genuinely large; default to doing small tasks inline.
- Match existing code style; make the minimal change that satisfies the request.
