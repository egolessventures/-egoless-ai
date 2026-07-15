#!/bin/bash
# Bulk rename hermes_cli → egoless_cli in test files
cd /home/kyler_andrews/egoless-ai
for f in tests/test_env_loader_op_bootstrap.py tests/test_project_metadata.py tests/test_stale_utils_module_import.py tests/tui_gateway/test_inline_rpc_gil_starvation.py tests/tui_gateway/test_finalize_session_persist.py tests/tui_gateway/test_mcp_late_refresh_thread_owner.py tests/tui_gateway/test_billing_rpc.py tests/tui_gateway/test_undo_command.py tests/tui_gateway/test_review_summary_callback.py tests/tui_gateway/test_subagent_child_mirror.py tests/tui_gateway/test_moa_reference_emit.py tests/tui_gateway/test_goal_command.py tests/tui_gateway/test_make_agent_provider.py tests/tui_gateway/test_compaction_status.py tests/tui_gateway/test_protocol.py tests/tui_gateway/test_pet_generate_rpc.py tests/tui_gateway/test_custom_provider_session_persistence.py tests/test_env_loader_secret_sources.py tests/test_cli_skin_integration.py tests/test_web_server.py tests/honcho_plugin/test_cli.py tests/honcho_plugin/test_oauth_flow.py tests/honcho_plugin/test_client.py tests/test_model_tools.py tests/test_yuanbao_integration.py tests/test_install_ps1_web_server_syntax_probe.py tests/test_tui_gateway_server.py tests/fixtures/plugins/example-dashboard/dashboard/plugin_api.py tests/test_transform_llm_output_hook.py tests/test_minimax_oauth.py tests/test_copilot_initiator.py; do
    if grep -q "hermes_cli" "$f"; then
        sed -i 's/hermes_cli/egoless_cli/g' "$f"
        echo "  Updated: $f"
    fi
done
echo "Done!"
