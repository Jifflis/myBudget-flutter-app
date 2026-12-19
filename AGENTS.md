# My Budgeter repository instructions

## Documentation and feature specifications

For every change, update the relevant documentation and feature specifications in the same change. This applies to new features, fixes, UI and wording changes, data changes, and release or workflow changes. Check the bundled functional guide, README, roadmap, and affected files in `docs/features/` for instructions, examples, or verification notes that need updating.

Update the existing specs for affected features. For a new feature, write a Markdown spec in `docs/features/<feature-name>.md` before changing implementation code. A roadmap entry can define the order of work, but the feature spec is where the behavior and acceptance criteria are recorded.

Each spec should cover:

- The user problem and intended outcome.
- Scope, including behavior that belongs to a later feature.
- The main user flows, entry points, and relevant empty, error, and edge states.
- Data and migration changes, including how the feature handles existing records. Describe offline behavior and any server or sync dependencies when applicable.
- Acceptance criteria and how to verify them.

Before handing off, confirm the docs and specs describe the implemented behavior. Record what was verified and any known limits. Include the documentation with the implementation in the same pull request. When the feature comes from [ROADMAP.md](ROADMAP.md), link its spec from the corresponding entry.
