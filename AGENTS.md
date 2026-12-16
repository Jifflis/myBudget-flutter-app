# My Budget repository instructions

## Feature specifications

For every new feature, write a Markdown feature spec in `docs/features/<feature-name>.md` before changing implementation code. A roadmap entry can define the order of work, but the feature spec is where the behavior and acceptance criteria are recorded.

Each spec should cover:

- The user problem and intended outcome.
- Scope, including behavior that belongs to a later feature.
- The main user flows, entry points, and relevant empty, error, and edge states.
- Data and migration changes, including how the feature handles existing records. Describe offline behavior and any server or sync dependencies when applicable.
- Acceptance criteria and how to verify them.

Keep the spec with the implementation. Update it when a feature decision changes, and record what was verified and any known limits before handing off the work. When the feature comes from [ROADMAP.md](ROADMAP.md), link its spec from the corresponding entry.
