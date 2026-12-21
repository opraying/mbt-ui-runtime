///|
fn fixed_layer_ops(
  vp : Ref[(Double, Double, Double)],
  frames : Map[Int32, (Double, Double, Double, Double)],
  hoisted : Map[Int32, Bool],
  can_hoist : Bool,
) -> @HostDriverCore.HostOps[Int32] {
  let next_id : Ref[Int32] = Ref(1)
  @HostDriverCore.HostOps::make(
    root_node=fn() { 0 },
    create_node=fn(_kind) {
      let id = next_id.val
      next_id.val += 1
      id
    },
    insert_before=fn(_p, _c, _b) { () },
    detach_node=fn(_id) { () },
    destroy_node=fn(_id) { () },
    set_prop=fn(_id, _p) { () },
    set_listener=fn(_id, _l) { () },
    engine_layout=true,
    viewport_size=fn() { vp.val },
    set_frame=fn(id, x, y, w, h) { frames[id] = (x, y, w, h) },
    set_top_layer=fn(id, on) {
      if can_hoist {
        hoisted[id] = on
      }
      can_hoist
    },
  )
}

///|
/// page (p-[10px]) > card (200x100) > backdrop (fixed inset-0) > panel (100x40)
fn fixed_layer_tree(session : UiHostSession[Int32]) -> (Int32, Int32, Int32) {
  session.begin_batch()
  let page = session.create_node(VStack)
  session.set_class(page, "flex flex-col w-full h-full p-[10px]")
  session.insert_before(0, page)
  let card = session.create_node(VStack)
  session.set_class(card, "flex flex-col w-[200px] h-[100px] overflow-hidden")
  session.insert_before(page, card)
  let backdrop = session.create_node(VStack)
  session.set_class(
    backdrop, "fixed inset-0 z-50 flex flex-col items-center justify-center",
  )
  session.insert_before(card, backdrop)
  let panel = session.create_node(VStack)
  session.set_class(panel, "w-[100px] h-[40px]")
  session.insert_before(backdrop, panel)
  session.end_batch()
  (card, backdrop, panel)
}

///|
test "position fixed: hoisted to the host top layer with a window-sized frame" {
  let vp : Ref[(Double, Double, Double)] = Ref((800.0, 600.0, 1.0))
  let frames : Map[Int32, (Double, Double, Double, Double)] = Map([])
  let hoisted : Map[Int32, Bool] = Map([])
  let session = UiHostSession::new(fixed_layer_ops(vp, frames, hoisted, true))
  let (card, backdrop, panel) = fixed_layer_tree(session)
  assert_eq(frames.get(card), Some((10.0, 10.0, 200.0, 100.0)))
  assert_eq(hoisted.get(backdrop), Some(true))
  assert_eq(frames.get(backdrop), Some((0.0, 0.0, 800.0, 600.0)))
  assert_eq(frames.get(panel), Some((350.0, 280.0, 100.0, 40.0)))
  // The viewport drives the fixed box even though nothing in the card changed.
  vp.val = (1000.0, 700.0, 1.0)
  session.begin_batch()
  session.end_batch()
  assert_eq(frames.get(backdrop), Some((0.0, 0.0, 1000.0, 700.0)))
  assert_eq(frames.get(panel), Some((450.0, 330.0, 100.0, 40.0)))
  // Dropping `fixed` hands the view back to its parent.
  session.begin_batch()
  session.set_class(backdrop, "flex flex-col w-full h-full")
  session.end_batch()
  assert_eq(hoisted.get(backdrop), Some(false))
  assert_eq(frames.get(backdrop), Some((0.0, 0.0, 200.0, 100.0)))
  session.dispose()
}

///|
test "position fixed: hosts without a top layer get parent-relative frames" {
  let vp : Ref[(Double, Double, Double)] = Ref((800.0, 600.0, 1.0))
  let frames : Map[Int32, (Double, Double, Double, Double)] = Map([])
  let hoisted : Map[Int32, Bool] = Map([])
  let session = UiHostSession::new(fixed_layer_ops(vp, frames, hoisted, false))
  let (_card, backdrop, panel) = fixed_layer_tree(session)
  assert_true(hoisted.is_empty())
  assert_eq(frames.get(backdrop), Some((-10.0, -10.0, 800.0, 600.0)))
  assert_eq(frames.get(panel), Some((350.0, 280.0, 100.0, 40.0)))
  session.dispose()
}
