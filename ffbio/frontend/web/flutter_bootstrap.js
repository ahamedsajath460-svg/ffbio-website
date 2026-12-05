{{flutter_js}}
{{flutter_build_config}}

// Reports real start-up progress to the loading page (window.ffStage / window.ffBytes in index.html).
// NOTE: helper names are different from the window.* ones on purpose (same name = endless recursion).
function reportStage(name) { if (window.ffStage) window.ffStage(name); }

// Downloads main.dart.js (the big app file) with a stream so we can show REAL download progress.
// The browser keeps it in its cache, so Flutter then loads the same file from cache (no 2nd download).
async function prefetchWithProgress(url) {
  var res = await fetch(url);
  if (!res.ok || !res.body) return;
  var len = Number(res.headers.get('content-length')) || 0;
  var encoded = !!res.headers.get('content-encoding');        // gzip / br: stream counts unpacked bytes
  var saved = 0;
  try { saved = Number(localStorage.getItem('ff_js_size')) || 0; } catch (e) {}
  var total = saved || (len ? (encoded ? len * 4 : len) : 0);  // exact after the first visit
  var reader = res.body.getReader(), got = 0;
  for (;;) {
    var r = await reader.read();
    if (r.done) break;
    got += r.value.length;
    if (window.ffBytes) window.ffBytes(got, total);
  }
  try { localStorage.setItem('ff_js_size', String(got)); } catch (e) {}
}

reportStage('boot');

(async function () {
  try {
    var b = _flutter.buildConfig && _flutter.buildConfig.builds && _flutter.buildConfig.builds[0];
    await prefetchWithProgress((b && b.mainJsPath) || 'main.dart.js');
  } catch (e) { /* progress is only cosmetic: if it fails, Flutter still starts below */ }

  _flutter.loader.load({
    serviceWorkerSettings: {
      serviceWorkerVersion: {{flutter_service_worker_version}},
    },
    onEntrypointLoaded: async function (engineInitializer) {
      reportStage('entry');
      var appRunner = await engineInitializer.initializeEngine();
      reportStage('engine');
      reportStage('run');
      await appRunner.runApp();
    },
  });
})();
