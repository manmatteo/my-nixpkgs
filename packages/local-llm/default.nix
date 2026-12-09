# Local LLM for Claude Code: a llama.cpp server plus the Claude Code settings that point at it.
#
# Returns three things:
#   serve-llm    starts the llama.cpp server (extra arguments are appended, so e.g.
#                `serve-llm --reasoning-preserve` overrides a default below);
#   claude-local `claude` pointed at that server, usable from any directory;
#   direnv-lib   a direnv lib file defining `use_local_llm`, for a (gitignored) .envrc:
#                    use flake
#                    use local_llm
#                so that anything started from that environment, like the VS Code extension
#                through mkhl.direnv, talks to the local model.
#
# The Claude Code side runs on its own config folder (CLAUDE_CONFIG_DIR, outside the repo), so
# Claude sessions that don't go through use_local_llm / claude-local are unaffected.
{ pkgs }:
let
  inherit (pkgs) lib;

  llamaHf = "unsloth/Qwen3.8-27B-GGUF:UD-Q3_K_XL";
  llamaModel = "Qwen3.8-27B";
  llamaPort = 8001;
  llamaUrl = "http://localhost:${toString llamaPort}";
  # Claude Code compacts at ctx - min(max output, 20000) - 13000 tokens: 64k ctx with 8k
  # output left ~44k for the conversation (32k left only ~11.5k, less than one big file);
  # 96k leaves ~75k. If macOS starts paging the weights (tok/s collapses, Pageouts in
  # `vm_stat` climb), go back to 65536.
  llamaContext = 98304;

  serve-llm = pkgs.writeShellApplication {
    name = "serve-llm";
    runtimeInputs = [ pkgs.llama-cpp ];
    text = ''
      # Memory: 12.2 GB of weights must stay resident on a 24 GB Mac. The defaults
      # (131k ctx = 8 GiB f16 KV, 8 GiB --cache-ram, vision projector) made macOS page
      # the weights from disk on every token (~0.1 tok/s). q8_0 KV is ~2 GiB at 64k, so
      # roughly 3 GiB at 96k (estimate, not measured: check "KV buffer size" at startup).
      # --kv-unified: either slot can use the whole context (-np 2 alone splits it).
      # --no-reasoning-preserve: with the patched template, only the latest reply keeps
      # its thinking in the prompt; thinking was ~80% of output and filled the window.
      # The patched template also accepts the system messages Claude Code sends
      # mid-conversation (the stock one raises "System message must be at the beginning").
      exec llama-server \
        -hf ${llamaHf} --alias ${llamaModel} --port ${toString llamaPort} \
        --ctx-size ${toString llamaContext} -np 2 --kv-unified \
        -ctk q8_0 -ctv q8_0 --cache-ram 0 --no-mmproj --flash-attn on \
        --no-reasoning-preserve --chat-template-file ${./qwen3.8-27b.jinja} \
        "$@"
    '';
  };

  # Claude Code settings for the local model only (written into CLAUDE_CONFIG_DIR below).
  claudeSettings = pkgs.writeText "claude-local-settings.json" (
    builtins.toJSON {
      permissions = {
        # Full Claude Code prompt minus tools a slow local model doesn't need:
        # ~4.6k tokens instead of ~21k (simple mode: ~1.1k, but no system prompt or CLAUDE.md).
        deny = [
          "Agent"
          "CronCreate"
          "CronDelete"
          "CronList"
          "EnterWorktree"
          "ExitWorktree"
          "ListAgents"
          "LSP"
          "Monitor"
          "NotebookEdit"
          "ReportFindings"
          "ScheduleWakeup"
          "SendMessage"
          "Skill"
          "TaskStop"
          "WebFetch"
          "WebSearch"
          "Workflow"
        ];
        # Auto mode can't work here (its safety check is a ~36k-token request with a
        # ~60 s timeout), so pre-approve the commands that kept the model waiting.
        # Project-specific ones (ruff, nix flake ...) belong in the project's .claude/settings*.json.
        defaultMode = "acceptEdits";
        allow = [
          "Bash(git status:*)"
          "Bash(git diff:*)"
          "Bash(git log:*)"
          "Bash(git show:*)"
        ];
      };
    }
  );

  # Point Claude Code at the local llama.cpp server (Anthropic-compatible /v1/messages).
  env = {
    ANTHROPIC_BASE_URL = llamaUrl;
    # Dummy token: llama-server needs none, and this keeps Claude Code from
    # using (and sending) the claude.ai login.
    ANTHROPIC_AUTH_TOKEN = "sk-no-key-required";
    ANTHROPIC_MODEL = llamaModel;
    ANTHROPIC_DEFAULT_OPUS_MODEL = llamaModel;
    ANTHROPIC_DEFAULT_SONNET_MODEL = llamaModel;
    ANTHROPIC_DEFAULT_HAIKU_MODEL = llamaModel;
    CLAUDE_CODE_SUBAGENT_MODEL = llamaModel;
    # Claude Code doesn't know this model and would otherwise assume a 1M-token window.
    CLAUDE_CODE_MAX_CONTEXT_TOKENS = toString llamaContext;
    # Default reply budget for unknown models is 32000 tokens, which leaves ~0 room
    # in a 32k window and makes Claude Code compact right away. Includes thinking.
    CLAUDE_CODE_MAX_OUTPUT_TOKENS = "8192";
    # Claude Code's default effort (high/xhigh) reaches the Qwen template as "xhigh",
    # which tells the model to think carefully and consider alternatives: 81% of its
    # output was thinking. medium adds no instruction; low asks for brief thinking.
    CLAUDE_CODE_EFFORT_LEVEL = "medium";
    # Prompt processing runs at ~30 tok/s here: allow up to 1 h per request
    # instead of the default 10 min, after which Claude Code aborts and retries.
    API_TIMEOUT_MS = "3600000";
  };
  exports = lib.concatStringsSep "\n" (
    lib.mapAttrsToList (name: value: "export ${name}=${lib.escapeShellArg value}") env
  );

  # `use_local_llm [config-dir]`: exports the variables above and prepares a separate Claude
  # Code config folder (default: one shared by all projects, outside any repository; Claude
  # Code keeps its session history per project path inside it). Your ~/.claude/CLAUDE.md is
  # linked in so it still applies. Written for direnv's bash, also sourced by claude-local.
  setupFunction = ''
    use_local_llm() {
      local dir="''${1:-''${XDG_STATE_HOME:-$HOME/.local/state}/claude-local}"
      ${exports}
      export CLAUDE_CONFIG_DIR="$dir"
      mkdir -p "$dir"
      cat ${claudeSettings} > "$dir/settings.json"
      if [ ! -e "$dir/CLAUDE.md" ] && [ -e "$HOME/.claude/CLAUDE.md" ]; then
        ln -s "$HOME/.claude/CLAUDE.md" "$dir/CLAUDE.md"
      fi
      [ -e "$dir/.claude.json" ] || echo '{"hasCompletedOnboarding": true}' > "$dir/.claude.json"
    }
  '';

  direnv-lib = pkgs.writeText "local-llm.sh" setupFunction;

  # Assumes `claude` is on PATH (it is not installed through Nix here).
  claude-local = pkgs.writeShellApplication {
    name = "claude-local";
    text = ''
      ${setupFunction}
      use_local_llm
      exec claude "$@"
    '';
  };
in
{
  inherit serve-llm claude-local direnv-lib;
}
