ravel_chat_css <- function() {
  "
  .ravel-shell { background: #fff; color: #292b2d; min-height: 100%; }
  .ravel-shell .form-control, .ravel-shell .selectize-input {
    border-radius: 3px; box-shadow: none; border-color: #c9cdcf;
  }
  .ravel-shell .btn { border-radius: 3px; box-shadow: none; margin: 0; }
  .ravel-shell .btn-primary { background: #2c5f5d; border-color: #2c5f5d; }
  .ravel-panel { padding-right: 16px; border-right: 1px solid #dfe2e3; }
  .ravel-panel details { border-top: 1px solid #dfe2e3; padding: 12px 0; }
  .ravel-panel summary { cursor: pointer; font-weight: 600; margin-bottom: 8px; }
  .ravel-panel details:not([open]) summary { margin-bottom: 0; }
  .ravel-panel .btn { margin: 0 4px 8px 0; }
  .ravel-panel pre { font-size: 11px; background: #f7f8f8; white-space: pre-wrap; }
  .ravel-chat-shell { margin-bottom: 12px; }
  .ravel-chat-topline { display: flex; justify-content: space-between; gap: 12px;
    align-items: baseline; padding: 0 0 8px; border-bottom: 1px solid #dfe2e3; }
  .ravel-chat-title, .ravel-preview-label { font-size: 14px; font-weight: 600; }
  .ravel-status-chip { font-size: 12px; color: #60666a; }
  .ravel-chat-log { height: calc(100vh - 450px); min-height: 220px; max-height: 600px;
    overflow-y: auto; padding: 4px 0; }
  .ravel-message { padding: 12px 0; border-bottom: 1px solid #e8eaeb; }
  .ravel-message-head { font-size: 12px; font-weight: 600; color: #60666a; margin-bottom: 6px; }
  .ravel-message-user .ravel-message-head { color: #2c5f5d; }
  .ravel-message-body { font-size: 13px; line-height: 1.5; overflow-wrap: anywhere; }
  .ravel-message-body p:last-child { margin-bottom: 0; }
  .ravel-message-body pre { font-size: 12px; background: #f7f8f8; border: 1px solid #e3e6e7;
    border-radius: 3px; padding: 10px; white-space: pre-wrap; overflow-wrap: normal; }
  .ravel-message-body table { border-collapse: collapse; width: 100%; }
  .ravel-message-body td, .ravel-message-body th { padding: 4px 8px;
    border-bottom: 1px solid #dfe2e3; text-align: left; }
  .ravel-empty-state { padding: 20px 0; color: #60666a; }
  .ravel-empty-title { font-weight: 600; margin-bottom: 4px; }
  .ravel-empty-body { font-size: 13px; }
  .ravel-context-shell { font-size: 12px; color: #60666a; padding: 8px 0; }
  .ravel-context-shell summary { cursor: pointer; }
  .ravel-context-shell details[open] summary { margin-bottom: 8px; }
  .ravel-context-path, .ravel-preview-shell textarea, .ravel-message-body pre {
    font-family: Consolas, 'Courier New', monospace; }
  .ravel-compose-shell { margin-bottom: 8px; }
  .ravel-compose-shell textarea { font-family: inherit; }
  .ravel-compose-shell .form-group, .ravel-preview-shell .form-group { margin-bottom: 0; }
  .ravel-actions { display: flex; align-items: center; flex-wrap: wrap; gap: 8px;
    margin: 8px 0 12px; }
  .ravel-preview-shell { border-top: 1px solid #dfe2e3; padding-top: 12px; }
  .ravel-preview-label { margin-bottom: 4px; }
  .ravel-preview-note { font-size: 12px; color: #60666a; margin-bottom: 8px; }
  .ravel-spinner { display: inline-block; width: 10px; height: 10px; margin-right: 6px;
    border: 2px solid #dfe2e3; border-top-color: #2c5f5d; border-radius: 50%;
    animation: ravel-spin 0.8s linear infinite; }
  @keyframes ravel-spin { to { transform: rotate(360deg); } }
  @media (max-width: 767px) {
    .ravel-panel { border-right: 0; border-bottom: 1px solid #dfe2e3;
      padding: 0 0 8px; margin-bottom: 12px; }
    .ravel-chat-log { height: 260px; }
  }
  "
}
