<!-- code-review-graph MCP tools -->
## MCP Tools: code-review-graph

This project has a code-review-graph knowledge graph available via MCP.
Use graph tools when working with code files (Python, JS, etc.) for
structural context like callers, dependents, and test coverage.

For markdown and config files, use standard Grep/Glob/Read tools directly.

### Key Tools

| Tool | Use when |
|------|----------|
| `detect_changes` | Reviewing code changes — gives risk-scored analysis |
| `get_review_context` | Need source snippets for review — token-efficient |
| `get_impact_radius` | Understanding blast radius of a change |
| `query_graph` | Tracing callers, callees, imports, tests, dependencies |
| `semantic_search_nodes` | Finding functions/classes by name or keyword |
