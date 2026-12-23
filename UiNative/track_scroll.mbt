///|
/// Keep how far `node` (a `scroll`) is scrolled in `x` and `y`, to bind to other
/// views: a line that shows how much was read, a picture that follows half as
/// far, a title that fades in. `AnimValue::interpolate` turns the way into what
/// they need. Nothing is styled, laid out or built again on the way.
///
/// It only follows: setting the values does not scroll.
pub fn[Msg, R] track_scroll(
  node : @Ui.ViewNode[Msg, R],
  x? : AnimValue,
  y? : AnimValue,
) -> @Ui.ViewNode[Msg, R] {
  with_props_and_events(node, [], [
    (
      "scroll",
      fn(ev) {
        if parse_scroll_pair(ev.value()) is Some((sx, sy)) {
          if x is Some(v) && v.peek() != sx {
            v.set(sx)
          }
          if y is Some(v) && v.peek() != sy {
            v.set(sy)
          }
        }
        Option::None
      },
    ),
  ])
}
