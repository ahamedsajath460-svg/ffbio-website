{{flutter_js}}
{{flutter_build_config}}

// Reports the real start-up stages to the loading page (see window.ffStage in index.html).
function ffStage(name) { if (window.ffStage) window.ffStage(name); }

ffStage('boot');

_flutter.loader.load({
  serviceWorkerSettings: {
    serviceWorkerVersion: {{flutter_service_worker_version}},
  },
  onEntrypointLoaded: async function (engineInitializer) {
    ffStage('entry');
    var appRunner = await engineInitializer.initializeEngine();
    ffStage('engine');
    ffStage('run');
    await appRunner.runApp();
  },
});
