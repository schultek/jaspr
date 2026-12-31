/// When a `SceneView` draws frames.
enum SceneRenderMode {
  /// Draws a frame each time the display refreshes.
  continuous,

  /// Draws a frame only when something in the scene changes.
  ///
  /// Animations keep the view drawing for as long as they play.
  /// Use `SceneViewController.requestFrame` after a change the engine can't notice.
  onDemand,
}
