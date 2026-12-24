class_name ParkHelpers
extends RefCounted
## Helpers for the phase 3 tests: making sites ready, opening trail along a
## planned route, and running the park.


## Marks every step of a site done (the debug way), so it counts as ready.
static func ready_site(s: GameSession, site: String) -> void:
	for step in GameSession.SITE_STEPS:
		s.debug.site_step(site, step, true)


## Opens trail along a baked route: clears what is in the way and digs where
## the trail is missing, as a ranger with a shovel and saw would. The route
## is followed three tiles wide.
static func open_route(s: GameSession, route: String) -> void:
	s.debug.open_route(route)


## Runs the park from now to a minute of today.
static func run_to(s: GameSession, minute: int) -> void:
	s.park.visitors.advance_to(float(minute))


## Digs trail straight from a to b, felling and clearing what stands in the way.
static func dig_line(s: GameSession, a: Vector2i, b: Vector2i) -> void:
	var t := a
	while t != b:
		if absi(b.x - t.x) > absi(b.y - t.y):
			t.x += signi(b.x - t.x)
		else:
			t.y += signi(b.y - t.y)
		if not s.land.obstacle_at(t).is_empty():
			s.debug.clear_obstacle(t)
		if s.world.is_solid(t):
			s.land._set_chopped(t, s.clock.absolute_day())
		if not s.world.ground_at(t) in ["trail", "boards"]:
			s.debug.dig(t)
