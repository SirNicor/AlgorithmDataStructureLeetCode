# PrefixSumPattern

When to apply: Range sums, subarray sum equals k, product except self.

Core idea / invariant: prefix[i+1] - prefix[i] equals the element; a hash of prefix sums turns range queries into lookups.

Task checklist: see PLAN.md (single source of truth).
