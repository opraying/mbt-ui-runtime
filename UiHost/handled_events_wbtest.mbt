///|
test "handled events: session forwards the mask once and clears it on destroy" {
  let calls : Array[(Int32, UInt32)] = []
  let next_id : Ref[Int32] = Ref(1)
  let ops = @HostDriverCore.HostOps::make(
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
    set_handled_events=fn(id, mask) { calls.push((id, mask)) },
  )
  let session = UiHostSession::new(ops)
  session.begin_batch()
  let panel = session.create_node(VStack)
  session.insert_before(0, panel)
  session.end_batch()
  guard session.get_node(panel) is Some(live) else { fail("no node") }
  session.set_host_node_handled_events(live, press=true, key=true)
  session.set_host_node_handled_events(live, press=true, key=true)
  assert_eq(calls, [(panel, 3U)])
  session.set_host_node_handled_events(live, press=false, key=true)
  assert_eq(calls, [(panel, 3U), (panel, 2U)])
  session.begin_batch()
  session.destroy_node(panel)
  session.end_batch()
  assert_eq(calls.last(), Some((panel, 0U)))
  session.dispose()
}
