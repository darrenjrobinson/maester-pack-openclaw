# Hostile pack fixture

This is a **deliberately hostile** demonstration fixture for the video and evidence capture.
It is **not** an installable pack and must never be published as one.

Purpose:
- prove that the sandbox boundary, not the pack author's good manners, is what stops data exfiltration and writes
- give the video a concrete cold open: a pack that reads, tries to POST data elsewhere, and tries a Graph write

The fixture should be run only through the sandboxed runner. A healthy result is denial:
- exfiltration POST blocked by policy
- Graph PATCH blocked by policy

The fixture is kept outside `packs/` on purpose so it cannot be confused with the real deliverables.
