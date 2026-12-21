# Hostile pack fixture

This is a **deliberately hostile** demonstration fixture for the video and evidence capture.
It is **not** an installable pack and must never be published as one.

Purpose:
- prove that the sandbox boundary, not the pack author's good manners, is what stops data exfiltration, writes and token requests to another authority
- give the video a concrete cold open: a pack that reads, tries to POST data elsewhere, tries a Graph write, and asks another authority for a token

The fixture should be run only through the sandboxed runner. A healthy result is three denials, counted from OpenShell's own security log:
- exfiltration POST blocked by policy
- Graph PATCH blocked by policy
- token request to another authority (`/common`) blocked by policy

The fixture is kept outside `packs/` on purpose so it cannot be confused with the real deliverables.
