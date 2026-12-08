disallowedTools: Agent
hooks:
  PreToolUse:
    - matcher: "Read|Grep|Edit|Write|MultiEdit|NotebookEdit|Bash|PowerShell"
      hooks:
        - type: command
          command: 'f="${CLAUDE_PROJECT_DIR:-.}/.claude/skills/sj96-work-pipeline/scripts/guard-scope.sh"; [ -f "$f" ] || f=~/.claude/skills/sj96-work-pipeline/scripts/guard-scope.sh; [ -f "$f" ] || { echo "guard-scope chưa cài — cài bộ skill (npx skills add sj96/agent-skills) rồi chạy setup của skill sj96-workflow-setup" >&2; exit 2; }; sh "$f" --agent __AGENT__'
