{
  local = [
    "flake-parts"
    "ghq-lookup"
    "git-commit"
    "gitlab-cli-tool"
    "nix-check"
    "nix-coding"
    "nix-config"
    "repo-wiki"
    "retro"
    "style"
    "ticket-plan"
    "ticket-run"
    "ticket-task"
  ];

  anthropic = [
    "skill-creator"
  ];

  # "<category>/<name>" under skills/ upstream; the skill name is the last part.
  mattpocock = [
    "engineering/research"
    "productivity/handoff"
  ];

  superpowers = [
    "brainstorming"
    "dispatching-parallel-agents"
    "executing-plans"
    "finishing-a-development-branch"
    "receiving-code-review"
    "requesting-code-review"
    "subagent-driven-development"
    "systematic-debugging"
    "test-driven-development"
    "using-git-worktrees"
    "using-superpowers"
    "verification-before-completion"
    "writing-plans"
    "writing-skills"
  ];

  social = [
    "idk"
    "social-context"
    "social-voice"
    "social-post"
    "social-thread"
    "social-carousel"
    "social-hook"
    "social-crosspost"
    "social-repurpose"
    "social-reply"
    "social-ad"
    "social-calendar"
    "social-audit"
    "social-check"
  ];
}
