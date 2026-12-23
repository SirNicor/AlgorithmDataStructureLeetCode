# FenwickTreePattern

When to apply: Point update plus prefix sum query, range sum mutable.

Core idea / invariant: Tree stores partial sums over lowbit ranges; both update and query walk O(log n) nodes.

Task checklist: see PLAN.md (single source of truth).
