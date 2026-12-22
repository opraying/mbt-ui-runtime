///|
/// Optional compositor/render-server motion capability table (`HostMotionOps[Node]`).
///
/// When a host supplies `motion` on `HostOps` (for example macOS AppKit backed by
/// Core Animation via `opraying/motion`), `UiHost` writes terminal
/// model values immediately and delegates smooth interpolation, velocity-continuous
/// additive residuals, enter/exit retire lifecycles, and shared-element geometry
/// transitions directly to the render server — skipping per-frame main-thread
/// stepping in `advance_frame_ms`.
pub struct HostMotionOps[Node] {
  animate_frame : (Node, @Taffy.Rect, @Taffy.Rect, @UiHostCore.AnimTransition) -> Unit
  animate_visuals : (
    Node,
    @FabricStyle.NodeVisuals,
    @FabricStyle.NodeVisuals,
    @FabricStyle.VisualPatch,
    @UiHostCore.AnimTransition,
  ) -> Unit
  animate_presence_enter : (
    Node,
    @UiHostCore.PresenceEffect,
    @UiHostCore.AnimTransition,
  ) -> Unit
  retire_node : (
    Node,
    @UiHostCore.PresenceEffect,
    @UiHostCore.AnimTransition,
    () -> Unit,
  ) -> Bool
  /// Like `retire_node`, for a node that stays (an overlay that is closed, not
  /// removed). The end state holds until `cancel_node`.
  animate_presence_exit : (
    Node,
    @UiHostCore.PresenceEffect,
    @UiHostCore.AnimTransition,
    () -> Unit,
  ) -> Bool
  presentation_frame : (Node) -> @Taffy.Rect?
  cancel_node : (Node) -> Unit
  sync_keyframe_animation : (Node, String?) -> Unit
}

///|
/// Construct a `HostMotionOps[Node]` capability table with sensible defaults for optional hooks.
pub fn[Node] HostMotionOps::make(
  animate_frame~ : (Node, @Taffy.Rect, @Taffy.Rect, @UiHostCore.AnimTransition) -> Unit,
  animate_visuals~ : (
    Node,
    @FabricStyle.NodeVisuals,
    @FabricStyle.NodeVisuals,
    @FabricStyle.VisualPatch,
    @UiHostCore.AnimTransition,
  ) -> Unit,
  animate_presence_enter? : (
    Node,
    @UiHostCore.PresenceEffect,
    @UiHostCore.AnimTransition,
  ) -> Unit,
  retire_node? : (
    Node,
    @UiHostCore.PresenceEffect,
    @UiHostCore.AnimTransition,
    () -> Unit,
  ) -> Bool,
  animate_presence_exit? : (
    Node,
    @UiHostCore.PresenceEffect,
    @UiHostCore.AnimTransition,
    () -> Unit,
  ) -> Bool,
  presentation_frame? : (Node) -> @Taffy.Rect?,
  cancel_node? : (Node) -> Unit,
  sync_keyframe_animation? : (Node, String?) -> Unit,
) -> HostMotionOps[Node] {
  {
    animate_frame,
    animate_visuals,
    animate_presence_enter: animate_presence_enter.unwrap_or(fn(_n, _fx, _tr) {
      ()
    }),
    retire_node: retire_node.unwrap_or(fn(_n, _fx, _tr, _done) { false }),
    animate_presence_exit: animate_presence_exit.unwrap_or(fn(
      _n,
      _fx,
      _tr,
      _done,
    ) {
      false
    }),
    presentation_frame: presentation_frame.unwrap_or(fn(_n) { None }),
    cancel_node: cancel_node.unwrap_or(fn(_n) { () }),
    sync_keyframe_animation: sync_keyframe_animation.unwrap_or(fn(_n, _anim) {
      ()
    }),
  }
}

///|
/// `HostOps::set_handled_events` bit: the node has a `click` / `press` handler.
pub const HOST_HANDLES_PRESS : UInt32 = 1

///|
/// `HostOps::set_handled_events` bit: the node has a `keydown` / `keyup` handler.
pub const HOST_HANDLES_KEY : UInt32 = 2

///|
/// `HostOps::set_handled_events` bit: the node has a `contextmenu` handler. A
/// host reports the secondary click on the innermost such node as
/// `Custom("contextmenu", [Num(x), Num(y)])`, in points from its top left corner.
pub const HOST_HANDLES_CONTEXT_MENU : UInt32 = 4

///|
/// `HostOps::set_handled_events` bit: the node has a `copy` handler. A host
/// reports the platform's Copy command (Command+C, the Edit menu) as
/// `Custom("copy", [])` on the innermost such node around what has the
/// keyboard, unless a text selection answers to it. The text comes back
/// through the `copy_clipboard` effect.
pub const HOST_HANDLES_COPY : UInt32 = 8

///|
/// `HostOps::set_handled_events` bit: the node has a handler for the pointer
/// itself (`pointerdown`, `pointermove`, `pointerup`, a pan). A custom view
/// with neither this nor `HOST_HANDLES_PRESS` is a picture: a press on it is a
/// press on the pressable around it.
pub const HOST_HANDLES_POINTER : UInt32 = 16

///|
/// Backend-agnostic capability table implemented by macOS AppKit, Linux GTK4, JS/Web, or MockNativeHost.
pub struct HostOps[Node] {
  root_node : () -> Node
  create_node : (@UiHostCore.NativeKind) -> Node
  insert_before : (Node, Node, Node?) -> Unit
  detach_node : (Node) -> Unit
  destroy_node : (Node) -> Unit
  set_prop : (Node, @UiHostCore.HostProp) -> Unit
  set_listener : (Node, ((@UiHostCore.HostEvent) -> Unit)?) -> Unit
  run_host_effect : (String, Node?, String) -> String
  set_window_title : (String) -> Unit
  schedule_flush : ((() -> Unit) -> Unit)?
  schedule_frame : (((Double) -> Unit) -> Unit)?
  commit : () -> Unit
  engine_layout : Bool
  viewport_size : () -> (Double, Double, Double)
  titlebar_safe_insets : () -> @UiHostCore.Insets
  measure_leaf : (Node, Double?, Double?) -> (Double, Double)
  /// First text baseline of a measured leaf, as an offset from the top of its
  /// border box (CSS `align-items: baseline`). `None` = synthesize from the box.
  leaf_baseline : (Node) -> Double?
  set_frame : (Node, Double, Double, Double, Double) -> Unit
  set_scroll_content_size : (Node, Double, Double) -> Unit
  set_scroll_offset : (Node, Double, Double) -> Unit
  bring_to_front : (Node, Node) -> Unit
  set_popover_frame : (Node, Double, Double) -> Unit
  /// Move a `position: fixed` node's native view into (`true`) or out of
  /// (`false`) a window-level top layer above all other content, so ancestor
  /// clips and stacking no longer apply. Returns `true` when the host did so;
  /// the layout engine then reports that node's frame in window coordinates.
  /// Hosts without a top layer return `false` (the default) and keep
  /// parent-relative frames.
  set_top_layer : (Node, Bool) -> Bool
  /// Which event families the node has its own handlers for, as a mask of
  /// `HOST_HANDLES_PRESS` / `HOST_HANDLES_KEY` (`0U` = none). Native
  /// dispatch is target-only: a node with its own press handler is the press
  /// target for clicks inside it (plain containers become pressable and no
  /// longer pass the click to an ancestor button), and a host can route
  /// window-level keys such as Escape to the nearest key handler. Defaults to
  /// a no-op.
  set_handled_events : (Node, UInt32) -> Unit
  apply_visuals : (Node, @FabricStyle.NodeVisuals, @FabricStyle.VisualPatch) -> Unit
  apply_layout : (Node, @Taffy.LayoutStyle?) -> Unit
  set_tracked_states : (Node, UInt32) -> Unit
  custom_views : Map[String, @UiHostCore.HostCustomViewSpec[Node]]
  motion : HostMotionOps[Node]?
  surface : @UiHostCore.SurfaceDyn?
  /// Optional opt-in predicate controlling whether a detached OS view may enter
  /// `UiHostSession`'s per-`NativeKind` `ViewRecyclePool` instead of being destroyed.
  /// Defaults to `false` so backends opt in once their `prepare_for_recycle` reset is wired.
  should_recycle : (@UiHostCore.NativeKind, Node) -> Bool
  /// Reset a detached OS view to a clean default state before entering the recycle pool.
  prepare_for_recycle : (@UiHostCore.NativeKind, Node) -> Unit
  /// Optional hook invoked right before a pooled OS view is handed to a newly created `HostNode`.
  on_reuse_recycled : (@UiHostCore.NativeKind, Node) -> Unit
  /// Modifier keys held during the event being delivered: `click` and
  /// `keydown` carry them to the app.
  event_modifiers : () -> @UiHostCore.InputModifiers
  /// Which click in a row the press being delivered is; 2 for a double click.
  event_clicks : () -> Int32
}

///|
/// Construct a `HostOps[Node]` capability table with optional defaults for effects, title, scheduling, layout engine, frame ticker, custom views, motion, recycling, and commit.
pub fn[Node] HostOps::make(
  root_node~ : () -> Node,
  create_node~ : (@UiHostCore.NativeKind) -> Node,
  insert_before~ : (Node, Node, Node?) -> Unit,
  detach_node~ : (Node) -> Unit,
  destroy_node~ : (Node) -> Unit,
  set_prop~ : (Node, @UiHostCore.HostProp) -> Unit,
  set_listener~ : (Node, ((@UiHostCore.HostEvent) -> Unit)?) -> Unit,
  run_host_effect? : (String, Node?, String) -> String,
  set_window_title? : (String) -> Unit,
  schedule_flush? : (() -> Unit) -> Unit,
  schedule_frame? : ((Double) -> Unit) -> Unit,
  commit? : () -> Unit,
  engine_layout~ : Bool = false,
  viewport_size? : () -> (Double, Double, Double),
  titlebar_safe_insets? : () -> @UiHostCore.Insets,
  measure_leaf? : (Node, Double?, Double?) -> (Double, Double),
  leaf_baseline? : (Node) -> Double?,
  set_frame? : (Node, Double, Double, Double, Double) -> Unit,
  set_scroll_content_size? : (Node, Double, Double) -> Unit,
  set_scroll_offset? : (Node, Double, Double) -> Unit,
  bring_to_front? : (Node, Node) -> Unit,
  set_popover_frame? : (Node, Double, Double) -> Unit,
  set_top_layer? : (Node, Bool) -> Bool,
  set_handled_events? : (Node, UInt32) -> Unit,
  apply_visuals? : (Node, @FabricStyle.NodeVisuals, @FabricStyle.VisualPatch) -> Unit,
  apply_layout? : (Node, @Taffy.LayoutStyle?) -> Unit,
  set_tracked_states? : (Node, UInt32) -> Unit,
  custom_views? : Map[String, @UiHostCore.HostCustomViewSpec[Node]],
  motion? : HostMotionOps[Node],
  surface? : @UiHostCore.SurfaceDyn,
  should_recycle? : (@UiHostCore.NativeKind, Node) -> Bool,
  prepare_for_recycle? : (@UiHostCore.NativeKind, Node) -> Unit,
  on_reuse_recycled? : (@UiHostCore.NativeKind, Node) -> Unit,
  event_modifiers? : () -> @UiHostCore.InputModifiers,
  event_clicks? : () -> Int32,
) -> HostOps[Node] {
  {
    root_node,
    create_node,
    insert_before,
    detach_node,
    destroy_node,
    set_prop,
    set_listener,
    run_host_effect: run_host_effect.unwrap_or(fn(_kind, _node, _arg) { "" }),
    set_window_title: set_window_title.unwrap_or(fn(_title) { () }),
    schedule_flush,
    schedule_frame,
    commit: commit.unwrap_or(fn() { () }),
    engine_layout,
    viewport_size: viewport_size.unwrap_or(fn() { (1280.0, 820.0, 1.0) }),
    titlebar_safe_insets: titlebar_safe_insets.unwrap_or(fn() {
      @UiHostCore.Insets::zero()
    }),
    measure_leaf: measure_leaf.unwrap_or(fn(_node, _w, _h) { (0.0, 0.0) }),
    leaf_baseline: leaf_baseline.unwrap_or(fn(_node) { None }),
    set_frame: set_frame.unwrap_or(fn(_node, _x, _y, _w, _h) { () }),
    set_scroll_content_size: set_scroll_content_size.unwrap_or(fn(
      _node,
      _w,
      _h,
    ) {
      ()
    }),
    set_scroll_offset: set_scroll_offset.unwrap_or(fn(_node, _x, _y) { () }),
    bring_to_front: bring_to_front.unwrap_or(fn(_parent, _child) { () }),
    set_popover_frame: set_popover_frame.unwrap_or(fn(_node, _w, _h) { () }),
    set_top_layer: set_top_layer.unwrap_or(fn(_node, _on) { false }),
    set_handled_events: set_handled_events.unwrap_or(fn(_node, _mask) { () }),
    apply_visuals: apply_visuals.unwrap_or(fn(_node, _vis, _patch) { () }),
    apply_layout: apply_layout.unwrap_or(fn(_node, _layout) { () }),
    set_tracked_states: set_tracked_states.unwrap_or(fn(_node, _mask) { () }),
    custom_views: custom_views.unwrap_or(Map([])),
    motion,
    surface,
    should_recycle: should_recycle.unwrap_or(fn(_kind, _node) { false }),
    prepare_for_recycle: prepare_for_recycle.unwrap_or(fn(_kind, _node) { () }),
    on_reuse_recycled: on_reuse_recycled.unwrap_or(fn(_kind, _node) { () }),
    event_modifiers: event_modifiers.unwrap_or(fn() {
      @UiHostCore.InputModifiers::none()
    }),
    event_clicks: event_clicks.unwrap_or(fn() { 1 }),
  }
}

///|
/// Recover the typed live host surface `S` attached via `SurfaceSlot::pack`, if matching.
pub fn[Node, S] HostOps::host_surface(
  self : HostOps[Node],
  slot : @UiHostCore.SurfaceSlot[S],
) -> S? {
  match self.surface {
    Some(packed) => slot.unpack(packed)
    None => None
  }
}

///|
/// Register a custom native widget implementation for `NativeKind::Custom(name)` directly on `HostOps`.
pub fn[Node] HostOps::define_view(
  self : HostOps[Node],
  name : String,
  spec : @UiHostCore.HostCustomViewSpec[Node],
) -> Unit {
  self.custom_views[name] = spec
}
