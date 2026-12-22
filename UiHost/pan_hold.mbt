///|
/// Resting while dragging (`pan_hold` on the node that is dragged, ms): the event
/// `pan_hold`, with the numbers of the pan, once the pointer has stayed in one
/// place that long. A folder opens then under what is held over it.

///|
/// How far the pointer may move and still rest.
const PAN_HOLD_SLOP : Double = 4.0

///|
priv struct PanHold[Node] {
  owner : HostNode[Node]
  delay_ms : Double
  mut gesture : @UiHostCore.PanGesture
  /// Where the pointer came to rest, and until when it has to stay.
  mut x : Double
  mut y : Double
  mut due_ms : Double
  mut waiting : Bool
}

///|
fn[Node] UiHostSession::now_ms(self : UiHostSession[Node]) -> Double {
  (self.now_us)().to_double() / 1000.0
}

///|
fn[Node] UiHostSession::pan_hold_waits(self : UiHostSession[Node]) -> Bool {
  self.pan_hold is Some(hold) && hold.waiting && !hold.owner.disposed
}

///|
/// Begin the wait afresh where the pointer is.
fn[Node] UiHostSession::restart_pan_hold(
  self : UiHostSession[Node],
  hold : PanHold[Node],
) -> Unit {
  hold.x = hold.gesture.dx
  hold.y = hold.gesture.dy
  hold.due_ms = self.now_ms() + hold.delay_ms
  if !hold.waiting {
    hold.waiting = true
    // Afresh; see `deliver_hover`.
    self.frame_late_gate.break_chain()
    self.frame_scheduled.val = false
    self.schedule_anim_tick()
  }
}

///|
/// A phase of a pan, with the gesture as it is reported.
fn[Node] UiHostSession::note_pan_hold(
  self : UiHostSession[Node],
  live : HostNode[Node],
  phase : @UiHostCore.PanPhase,
  g : @UiHostCore.PanGesture,
) -> Unit {
  match phase {
    Start => {
      self.pan_hold = None
      if live.props.get("custom:pan_hold") is Some(CustomProp(_, Num(ms))) &&
        ms > 0.0 {
        let hold = {
          owner: live,
          delay_ms: ms,
          gesture: g,
          x: g.dx,
          y: g.dy,
          due_ms: 0.0,
          waiting: false,
        }
        self.pan_hold = Some(hold)
        self.restart_pan_hold(hold)
      }
    }
    Move =>
      if self.pan_hold is Some(hold) && hold.owner.id == live.id {
        hold.gesture = g
        if (g.dx - hold.x).abs() > PAN_HOLD_SLOP ||
          (g.dy - hold.y).abs() > PAN_HOLD_SLOP {
          self.restart_pan_hold(hold)
        }
      }
    End | Cancel => self.pan_hold = None
  }
}

///|
/// Check the wait, once per frame.
fn[Node] UiHostSession::step_pan_hold(self : UiHostSession[Node]) -> Unit {
  if self.pan_hold_waits() &&
    self.pan_hold is Some(hold) &&
    self.now_ms() >= hold.due_ms {
    hold.waiting = false
    self.dispatch_node_event(
      hold.owner,
      Custom("pan_hold", [Str(hold.gesture.encode())]),
    )
  }
}
