///|
/// Dragging in a scroll view (`pan_scrolls` on the node that is dragged): near an
/// edge the view scrolls on by itself, and what it scrolls counts as movement, so
/// `dx` and `dy` are distances in the content. Lives in the session, on host
/// frames, like the delayed hover.

///|
/// How near to an edge it begins.
const PAN_EDGE : Double = 32.0

///|
/// Pixels per ms at the edge; twice that well beyond it.
const PAN_SCROLL_SPEED : Double = 0.7

///|
priv struct PanScroll[Node] {
  owner : HostNode[Node]
  view : HostNode[Node]
  horizontal : Bool
  /// Where the pointer went down on the window, along the axis.
  start : Double
  /// The offset of the view at that time.
  from : Double
  /// As the pointer moved, without what was scrolled.
  mut gesture : @UiHostCore.PanGesture
  /// Frames were asked for and still come.
  mut awake : Bool
}

///|
fn[Node] pan_scrolls(live : HostNode[Node]) -> Bool {
  live.props.get("custom:pan_scrolls") is Some(CustomProp(_, Bool(true)))
}

///|
fn[Node] PanScroll::offset(self : PanScroll[Node]) -> Double {
  if self.horizontal {
    self.view.scroll_offset_x
  } else {
    self.view.scroll_offset_y
  }
}

///|
/// The gesture as the owner hears it.
fn[Node] PanScroll::in_content(
  self : PanScroll[Node],
) -> @UiHostCore.PanGesture {
  let g = self.gesture
  let by = self.offset() - self.from
  if self.horizontal {
    { ..g, move_x: g.move_x + by, dx: g.dx + by, }
  } else {
    { ..g, move_y: g.move_y + by, dy: g.dy + by, }
  }
}

///|
/// Pixels per ms to scroll now, negative towards the start.
fn[Node] UiHostSession::pan_scroll_speed(
  self : UiHostSession[Node],
  pan : PanScroll[Node],
) -> Double {
  guard self.presentation_frame_of(pan.view.id) is Some(f) else { return 0.0 }
  let (at, lo, hi) = if pan.horizontal {
    (pan.start + pan.gesture.dx, f.x, f.x + f.w)
  } else {
    (pan.start + pan.gesture.dy, f.y, f.y + f.h)
  }
  let edge = PAN_EDGE.min((hi - lo) / 4.0)
  let speed = fn(depth : Double) {
    (depth / edge).max(0.0).min(2.0) * PAN_SCROLL_SPEED
  }
  // Only the way the drag went: taking a row at the edge inwards scrolls nothing.
  if at < lo + edge && at < pan.start {
    -speed(lo + edge - at)
  } else if at > hi - edge && at > pan.start {
    speed(at - (hi - edge))
  } else {
    0.0
  }
}

///|
/// The offset after `dt_ms` at the present speed.
fn[Node] UiHostSession::pan_scroll_target(
  self : UiHostSession[Node],
  pan : PanScroll[Node],
  dt_ms : Double,
) -> Double {
  let mut size = 0.0
  for child in pan.view.children {
    if child.last_frame is Some(f) {
      size = size.max(if pan.horizontal { f.x + f.w } else { f.y + f.h })
    }
  }
  let room = match pan.view.last_frame {
    Some(f) => size - (if pan.horizontal { f.w } else { f.h })
    None => 0.0
  }
  let now = pan.offset()
  let speed = self.pan_scroll_speed(pan)
  // Not back from where the view is already overscrolled.
  if speed < 0.0 {
    (now + speed * dt_ms).max(0.0).min(now)
  } else {
    (now + speed * dt_ms).min(room).max(now)
  }
}

///|
fn[Node] UiHostSession::pan_scroll_runs(self : UiHostSession[Node]) -> Bool {
  self.pan_scroll is Some(pan) &&
  !pan.owner.disposed &&
  !pan.view.disposed &&
  self.pan_scroll_target(pan, 16.0) != pan.offset()
}

///|
/// A phase of a pan; gives the gesture to report for it.
fn[Node] UiHostSession::note_pan(
  self : UiHostSession[Node],
  live : HostNode[Node],
  phase : @UiHostCore.PanPhase,
  g : @UiHostCore.PanGesture,
) -> @UiHostCore.PanGesture {
  if phase is Start {
    self.pan_scroll = None
    guard pan_scrolls(live) && self.presentation_frame_of(live.id) is Some(at) else {
      return g
    }
    let mut up = live.parent
    while up is Some(view) {
      if view.kind == Scroll {
        let horizontal = view.props.get("horizontal") is Some(Horizontal(true))
        self.pan_scroll = Some({
          owner: live,
          view,
          horizontal,
          start: if horizontal {
            at.x + g.x0
          } else {
            at.y + g.y0
          },
          from: if horizontal {
            view.scroll_offset_x
          } else {
            view.scroll_offset_y
          },
          gesture: g,
          awake: false,
        })
        break
      }
      up = view.parent
    }
    return g
  }
  guard self.pan_scroll is Some(pan) && pan.owner.id == live.id else {
    return g
  }
  pan.gesture = g
  let out = pan.in_content()
  if phase is Move {
    if !pan.awake && self.pan_scroll_runs() {
      pan.awake = true
      // Afresh; see `deliver_hover`.
      self.frame_late_gate.break_chain()
      self.frame_scheduled.val = false
      self.schedule_anim_tick()
    }
  } else {
    self.pan_scroll = None
  }
  out
}

///|
/// Report the drag again: the content moved under the pointer.
fn[Node] UiHostSession::repeat_pan(
  self : UiHostSession[Node],
  view : HostNode[Node],
) -> Unit {
  if self.pan_scroll is Some(pan) &&
    pan.view.id == view.id &&
    !pan.owner.disposed {
    let g = pan.in_content()
    self.note_pan_hold(pan.owner, Move, g)
    self.dispatch_node_event(pan.owner, Pan(Move, g))
  }
}

///|
/// Scroll on, once per frame.
fn[Node] UiHostSession::step_pan_scroll(
  self : UiHostSession[Node],
  dt_ms : Double,
) -> Unit {
  guard self.pan_scroll is Some(pan) else { return }
  if !self.pan_scroll_runs() {
    pan.awake = false
    return
  }
  let view = pan.view
  let to = self.pan_scroll_target(pan, dt_ms)
  if pan.horizontal {
    view.scroll_offset_x = to
  } else {
    view.scroll_offset_y = to
  }
  let (x, y) = (view.scroll_offset_x, view.scroll_offset_y)
  note_scroll_report(view, x, y)
  if view.host_view_alive {
    (self.host.set_scroll_offset)(view.node, x, y)
  }
  if self.layout_driver is Some(d) {
    (d.apply_sticky_headers)(view)
  }
  // Not every host reports a scroll it was told to do.
  self.dispatch_node_event(view, Scroll(x, y))
  self.repeat_pan(view)
}
