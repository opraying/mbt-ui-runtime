///|
/// Delayed hover (`hover_delay`, ms): what a tooltip needs so it does not
/// flash while the pointer passes by. Lives in the session, on host frames, so
/// every host behaves the same without its own timer.

///|
/// After one delayed hover ends, the next one within this window is immediate:
/// moving along a toolbar shows each tooltip at once.
const HOVER_WARM_MS : Double = 300.0

///|
priv struct HoverDelay {
  /// Bumped to cancel the pending wait.
  mut token : Int32
  /// Node whose delayed hover has been reported.
  mut shown : Int32?
  mut warm_until_ms : Double
  /// The running wait; returns `true` once it is over (shown or cancelled).
  mut pending : (() -> Bool)?
}

///|
fn HoverDelay::new() -> HoverDelay {
  { token: 0, shown: None, warm_until_ms: -1.0, pending: None, }
}

///|
/// Check the running wait, once per `advance_frame_ms`.
fn HoverDelay::poll(self : HoverDelay) -> Unit {
  if self.pending is Some(done) && done() {
    self.pending = None
  }
}

///|
fn[Node] UiHostSession::deliver_hover(
  self : UiHostSession[Node],
  live : HostNode[Node],
  entered : Bool,
  emit : (HostNode[Node], @UiHostCore.HostEvent) -> Unit,
) -> Unit {
  let delay_ms = match live.props.get("custom:hover_delay") {
    Some(CustomProp(_, Num(n))) => n
    _ => 0.0
  }
  if delay_ms <= 0.0 {
    emit(live, Hover(entered))
    return
  }
  let st = self.hover_delay
  let now_ms = fn() { (self.now_us)().to_double() / 1000.0 }
  st.token += 1
  st.pending = None
  if !entered {
    // Never shown: leaving early reports nothing.
    if st.shown == Some(live.id) {
      st.shown = None
      st.warm_until_ms = now_ms() + HOVER_WARM_MS
      emit(live, Hover(false))
    }
    return
  }
  let show = fn() {
    st.shown = Some(live.id)
    emit(live, Hover(true))
  }
  guard self.host.schedule_frame is Some(_) && now_ms() > st.warm_until_ms else {
    show()
    return
  }
  let token = st.token
  let due_ms = now_ms() + delay_ms
  st.pending = Some(fn() {
    if st.token != token || self.disposed.val || live.disposed || !live.hovered {
      return true
    }
    if now_ms() < due_ms {
      return false
    }
    // Cleared first: `show` runs app code that may start another hover.
    st.pending = None
    show()
    st.pending is None
  })
  // Waits on the session's own frame tick: a host may hold a single frame
  // callback, so a second requester would knock out running animations. Asked
  // for afresh because a host that owns its loop never consumes the last one.
  self.frame_late_gate.break_chain()
  self.frame_scheduled.val = false
  self.schedule_anim_tick()
}
