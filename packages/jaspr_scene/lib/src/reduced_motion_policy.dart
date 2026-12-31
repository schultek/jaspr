/// How a `SceneView` exposes the user's preference for reduced motion through `SceneScope.reducedMotion`.
enum ReducedMotionPolicy {
  /// Uses the `prefers-reduced-motion` setting of the browser.
  respectPlatform,

  /// Always reports `false`.
  ignore,
}
