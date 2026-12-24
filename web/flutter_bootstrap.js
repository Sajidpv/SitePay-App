{{flutter_js}}
{{flutter_build_config}}

/* SitePay bootstrap: self-hosted CanvasKit (build with --no-web-resources-cdn) and a loader splash
   (index.html) that stays up until Flutter's `flutter-first-frame` event. */
_flutter.loader.load({
  onEntrypointLoaded: async function (engineInitializer) {
    try {
      if (window.__spStage) window.__spStage(1);
      var appRunner = await engineInitializer.initializeEngine({ useColorEmoji: false });
      if (window.__spStage) window.__spStage(2);
      await appRunner.runApp();
      if (window.__spStage) window.__spStage(3);
    } catch (e) {
      if (window.__spFail) window.__spFail();
      throw e;
    }
  },
});
