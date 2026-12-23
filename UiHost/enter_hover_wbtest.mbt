///|
test "starting: classes become the enter effect on native hosts" {
  let fx = fn(cls : String) {
    starting_class_effect(cls).map(fn(e) { e.encode() })
  }
  let enc = fn(e : @UiHostCore.PresenceEffect) { Some(e.encode()) }
  assert_eq(fx("p-2 opacity-0 scale-95"), None)
  assert_eq(fx("starting:opacity-0 transition-all"), enc(Fade))
  assert_eq(
    fx("starting:opacity-0 starting:scale-[0.97] duration-150"),
    enc(Grow(scale=0.97)),
  )
  assert_eq(fx("starting:scale-95"), enc(Grow(scale=0.95)))
  assert_eq(
    fx("starting:opacity-0 starting:-translate-y-1"),
    enc(Slide(dx=0.0, dy=-4.0)),
  )
  // What is not said to be transparent is seen all the way.
  assert_eq(fx("starting:translate-x-[320px]"), enc(Shift(dx=320.0, dy=0.0)))
}
