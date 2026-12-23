///|
pub using @UiHostCore {type DragAxis, throw_distance}

///|
/// Let the user move `node`, in the directions there is a `DragAxis` for.
///
/// The value in the axis is where the view is. The move is written straight to
/// the view: nothing is styled, laid out or built again on the way, and it can
/// be bound to other views too (`bind_translate_x`, `bind_opacity`…).
///
/// - `handle=true`: `node` is only what is taken hold of, and does not move
///   itself. Bind the values to what should.
/// - `key_step`: arrow keys move it as well, by this much or from stop to stop,
///   with Shift ten times as far; Home and End go to the ends. The view can then
///   be focused; give it a role and a name.
/// - `on_drop`: let go, with the speed it had; `on_settle`: it has come to rest,
///   by itself or after a key.
pub fn[Msg, R] draggable(
  node : @Ui.ViewNode[Msg, R],
  x? : DragAxis,
  y? : DragAxis,
  threshold~ : Double = 3.0,
  capture~ : Bool = false,
  handle~ : Bool = false,
  key_step? : Double,
  disabled~ : () -> Bool = fn() { false },
  cursor~ : String = "grab",
  drag_cursor~ : String = "grabbing",
  on_grab~ : (PanGesture) -> Unit = fn(_) {  },
  on_drag~ : (PanGesture) -> Unit = fn(_) {  },
  on_drop~ : (PanGesture) -> Unit = fn(_) {  },
  on_settle~ : () -> Unit = fn() {  },
) -> @Ui.ViewNode[Msg, R] {
  let axis = match (x, y) {
    (Some(_), Option::None) => @UiHostCore.PanAxis::Horizontal
    (Option::None, Some(_)) => @UiHostCore.PanAxis::Vertical
    _ => @UiHostCore.PanAxis::Any
  }
  // One word when all of it is at rest, not one for each direction.
  let moving = Ref(0)
  let let_go = fn(moves : Array[(DragAxis, (() -> Unit) -> Unit)]) {
    let turn = moving.val / 4 * 4 + 4
    moving.val = turn + moves.length()
    for move_ in moves {
      (move_.1)(fn() {
        if moving.val > turn && moving.val < turn + 4 {
          moving.val -= 1
          if moving.val == turn {
            on_settle()
          }
        }
      })
    }
  }
  let gesture = fn(
    name : String,
    run : (PanGesture) -> Unit,
  ) -> (String, (@Ui.DomEventPayload) -> Msg?) {
    (
      name,
      fn(ev) {
        if PanGesture::decode(ev.value()) is Some(g) {
          run(g)
        }
        Option::None
      },
    )
  }
  let axes = [x, y].filter_map(fn(a) { a })
  let held = fn() { axes.iter().any(fn(a) { a.is_held() }) }
  let events = [
    gesture("pan_start", fn(g) {
      guard !disabled() else { return }
      moving.val = moving.val / 4 * 4 + 4
      for a in axes {
        a.grab()
      }
      if x is Some(a) {
        a.drag_to(g.dx)
      }
      if y is Some(a) {
        a.drag_to(g.dy)
      }
      on_grab(g)
    }),
    gesture("pan_move", fn(g) {
      guard held() else { return }
      if x is Some(a) {
        a.drag_to(g.dx)
      }
      if y is Some(a) {
        a.drag_to(g.dy)
      }
      on_drag(g)
    }),
    gesture("pan_end", fn(g) {
      guard held() else { return }
      let moves : Array[(DragAxis, (() -> Unit) -> Unit)] = []
      // The gesture tells points a millisecond.
      if x is Some(a) {
        moves.push(
          (a, fn(done) { ignore(a.let_go(g.vx * 1000.0, on_settle=done)) }),
        )
      }
      if y is Some(a) {
        moves.push(
          (a, fn(done) { ignore(a.let_go(g.vy * 1000.0, on_settle=done)) }),
        )
      }
      on_drop(g)
      let_go(moves)
    }),
    gesture("pan_cancel", fn(_) {
      for a in axes {
        a.give_up()
      }
    }),
  ]
  let props : Array[(String, @Ui.PropValue)] = [
    ("pan_enabled", Bool(true)),
    ("pan_threshold", Num(threshold)),
    ("pan_axis", Str(axis.to_token())),
    ("pan_capture", Bool(capture)),
    ("cursor", Str(cursor)),
    ("drag_cursor", Str(drag_cursor)),
  ]
  if key_step is Some(step) {
    props.push(("tabIndex", Num(0.0)))
    events.push(
      (
        "keydown",
        fn(ev : @Ui.DomEventPayload) {
          guard !disabled() && !held() else { return Option::None }
          let step = if ev.shift_key() { step * 10.0 } else { step }
          let nudge = fn(a : DragAxis?, forward : Bool) {
            if a is Some(a) {
              ignore(a.nudge(forward~, step~, on_settle~))
            }
          }
          match ev.key() {
            "ArrowLeft" => nudge(x, false)
            "ArrowRight" => nudge(x, true)
            "ArrowUp" => nudge(y, false)
            "ArrowDown" => nudge(y, true)
            "Home" | "End" as key =>
              for a in axes {
                ignore(a.to_end(forward=key == "End", on_settle~))
              }
            _ => ()
          }
          Option::None
        },
      ),
    )
  }
  let node = match node.to_vnode() {
    // A component has no props of its own: something around it is dragged.
    Child(cm) => {
      let mut b : @Ui.ViewBuilder[Msg, R] = @Ui.ViewBuilder::make("ui:vstack").prop_str(
        "class", "flex flex-col min-w-0",
      )
      if !cm.key.is_empty() {
        b = b.key(cm.key)
      }
      b.children([node])
    }
    _ => node
  }
  let node = with_props_and_events(node, props, events)
  if handle {
    return node
  }
  bind_anim_style(
    node,
    translate_x?=x.map(fn(a) { fn() { a.value.get() } }),
    translate_y?=y.map(fn(a) { fn() { a.value.get() } }),
  )
}
