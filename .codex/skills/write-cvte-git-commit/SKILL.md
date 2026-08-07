---
name: write-cvte-git-commit
description: Generate, review, rewrite, validate, or execute Git commit messages that follow the CVTE system-software LOG standard. Use when Codex needs to inspect staged changes, choose bugfix/feature/config/merge/revert, add JIRA/customer/module/part/step/common tags, write the required English subject plus what/why/how body, review an existing commit message, or prepare a compliant git commit.
---

# Write CVTE Git Commit

Produce commit messages from repository evidence, not from filenames or a vague summary alone.

## Workflow

1. Inspect the intended scope.
   - Run `git status --short`.
   - Run `git diff --cached --stat` and `git diff --cached` when changes are staged.
   - If nothing is staged, inspect unstaged changes only to draft a message; do not stage files unless the user asks.
   - Preserve unrelated changes and keep one problem or coherent configuration operation per commit.

2. Choose the first keyword.
   - `revert`: only undoing a previously committed change with Git revert semantics.
   - `merge`: only importing an identifiable existing commit/change from another branch or buglist. A manual compare-and-reimplement result is normally `feature`. Classify vendor changes by content.
   - `config`: customer-specific configuration or parameter changes that do not alter system/default behavior. Common/default/system parameters are not `config`.
   - `bugfix`: defect correction, compile failure, incorrect logic or parameters, stability/performance correction, static-analysis correction, or corrective vendor patch.
   - `feature`: requirement or behavior change, new capability, functional enhancement, refactor/cleanup, common/default configuration behavior, or any ambiguous case not covered by the whitelist.

3. Collect second keywords from evidence or ask for missing required identifiers.
   - Gerrit work requires `[JIRA#PROJECT-123]`.
   - Add customer, module, bug ID, OCS/MODEL_ID, BSP, APK, source branch/version, or reverted version when applicable.
   - Add `common`, `continue`, `partm/n`, or `stepx` only when their documented meaning applies.
   - Multiple second keywords are allowed; order is not significant.
   - Prefer lowercase general keywords. Preserve the required case of identifiers, customer names, and hardware names.

4. Draft exactly this structure:

   ```text
   [first-keyword][second-keyword...] Concise English summary

   [what] Describe the changed behavior, files/modules, and scope.
   [why] Describe the root cause, requirement, or reason for the change.
   [how] Describe the implementation, important decisions, and risk controls.
   ```

   Keep `what`, `why`, and `how` distinct. Do not merely repeat the subject. Use `none` only where the standard explicitly permits it and there is genuinely nothing meaningful to add.

5. Apply keyword-specific requirements.
   - `bugfix`: state the defect, root cause, and concrete correction. Include customer/bug tracking identifiers when available.
   - `feature`: state the requirement or enhancement and explain why the implementation is designed this way.
   - `config`: identify affected customer/configuration/OCS/MODEL_ID. Multiple related configuration files may share one commit when listed clearly.
   - `merge`: identify bug ID or source branch/version and preserve the original subject and `what/why/how` as closely as possible.
   - `revert`: identify the reverted version/commit and explain why it must be reverted. Do not use `revert` for a new requirement that merely restores old behavior.

6. Validate before presenting or committing.

   Resolve the validator path relative to this skill directory, not the target repository.

   ```powershell
   python <skill-directory>/scripts/validate_commit_msg.py <message-file>
   python <skill-directory>/scripts/validate_commit_msg.py <message-file> --require-jira
   ```

   Resolve all errors. Treat warnings as review prompts.

7. Commit only when requested.
   - Recheck `git diff --cached --stat` immediately before committing.
   - Do not stage unrelated files.
   - Use the validated multiline message without flattening or removing the blank line.
   - Report the resulting commit hash and subject.

## Review Checklist

- Does the first keyword describe the intent rather than the mechanical action?
- Is the subject an English summary and is there one blank line after it?
- Are required JIRA/customer/source/version identifiers present?
- Does `what` say what changed, `why` explain the cause, and `how` explain the implementation?
- Could a reviewer and the author one month later understand the decision?
- Is the commit limited to one problem or one coherent configuration operation?
- Are `merge` and `revert` being used only for their Git-history meanings?

## Detailed Standard

Read [references/commit-standard.md](references/commit-standard.md) when classification is uncertain, when selecting second keywords, or when examples are needed.
