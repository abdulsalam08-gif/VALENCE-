// Global error logging only. We deliberately do NOT overwrite #root.innerHTML.
// React owns the #root container; wiping it with innerHTML destroys React's
// managed DOM, which then makes React's next commit throw
// "Failed to execute 'removeChild' on 'Node': The node to be removed is not
// a child of this node" (a crash cascade that re-fires this handler).
// React's ErrorBoundary already renders a proper error UI for render-time
// errors; non-render errors (network/auth failures etc.) are logged here
// so they remain visible without nuking the app.
(function () {
  function logError(label, msg, stack) {
    try {
      console.error('[' + label + ']', msg, stack || '');
    } catch (_) { /* ignore logging failures */ }
  }
  window.addEventListener('error', function (e) {
    logError('error', e.message || 'Error', e.error && e.error.stack);
  });
  window.addEventListener('unhandledrejection', function (e) {
    var r = e.reason;
    logError(
      'unhandledrejection',
      (r && r.message) ? r.message : String(r),
      r && r.stack
    );
  });
})();
