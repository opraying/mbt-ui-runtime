///|
/// `elapse_ms`: a view that holds a value above zero for that long gets one
/// `elapse` event. Another value starts anew, zero stops. What a message needs
/// that goes away by itself, on session frames like `hover_delay`.
priv struct Elapsing[Node] {
  live : HostNode[Node]
  due_ms : Double
}

///|
fn[Node] UiHostSession::start_elapsing(
  self : UiHostSession[Node],
  live : HostNode[Node],
  ms : Double,
) -> Unit {
  self.elapsing.retain(fn(e) { e.live.id != live.id })
  if ms <= 0.0 {
    return
  }
  let now = (self.now_us)().to_double() / 1000.0
  self.elapsing.push({ live, due_ms: now + ms, })
  self.frame_late_gate.break_chain()
  self.frame_scheduled.val = false
  self.schedule_anim_tick()
}

///|
/// Once per `advance_frame_ms`.
fn[Node] UiHostSession::poll_elapsing(self : UiHostSession[Node]) -> Unit {
  if self.elapsing.is_empty() {
    return
  }
  let now = (self.now_us)().to_double() / 1000.0
  let due = self.elapsing.filter(fn(e) { e.live.disposed || now >= e.due_ms })
  if due.is_empty() {
    return
  }
  // Taken out first: a listener may start another wait.
  self.elapsing.retain(fn(e) { !(e.live.disposed || now >= e.due_ms) })
  for e in due {
    if !e.live.disposed {
      self.dispatch_node_event(e.live, Custom("elapse", []))
    }
  }
}
