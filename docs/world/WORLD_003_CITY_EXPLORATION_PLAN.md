# WORLD-003: a city worth exploring

Work from `feature/world-002-organic-neighborhoods`. Keep `main` and the separate MAP-002 UI draft untouched until the integration gate is approved. Reference is street-scale clarity and coherent neighborhoods, not imported GTA assets or copied geography.

## A. Realistic street frontages and reliable roads
- Replace repetitive façade boxes with distinctly shaped market, residential, mixed-use and civic fronts. Place entrances toward a nearby street instead of always facing north. Use muted plaster, dark storefront glazing, window reveals, ledges, parapets and rooftop utilities.
- Keep 19 real building shells, footprints, collider transforms, 42 road edges and all lane IDs. Use one detail surface per building with distance culling; preserve the old shell and collision at distance. Face the road ribbon triangles upward so the actual asphalt supports the player and vehicles.
- Exit gate: physical frontage/render test, curved road surface raycasts and connected-road/traffic regressions. Also review on foot and in car/bike at eye height. No measured FPS or physical-device claims yet.

## B. Larger, navigable districts rather than decorative backdrop
1. Keep the existing central core as the safe starting area. Extend the north-east street links with an original market-to-transit district and two ways back to the core. Add a pedestrian shortcut, market street, transit stop and a quiet residential edge to make the loop worth exploring. Reuse the same real road coordinates for asphalt, traffic, routing and map geometry.
2. Add a different south-west route after the first district passes: wider through road, compact service street, park walkway and a skyline landmark visible from the core. Expand in bounded chunks and stream or cull decorative detail beyond street range.
3. Use appended road/lanes with a reserved allocation; do not renumber saved lane IDs. Verify road clearance, drivable end-to-end loops, emergency turnaround routes, traffic priority, waypoint parity and mission access. No false storefront accessibility indicators or fake untraversable road connections.
4. Acceptance route: on foot from Old Bus Stop through the market to the park; drive both new connections in a car and motorcycle; reload at both ends; repeat with live NPC traffic and navigation. On Android compare memory, frame pacing, touches and draw calls to the exact pre-expansion build.

## C. Car visuals after the first city loop is safe
Add original body silhouettes and materials for compact, sedan and service vehicles. Keep current wheelbase, collision, turning radius, seat and camera anchors unless tested separately. Match headlamps, tail lamps, window tint and wheels to each shape, with lightweight distant detail. Verify vehicle entry, reverse, parking, collisions and NPC variety before widening the fleet.

## B1 checkpoint: North Depot Quarter

The first real extension is a **72 × 54 m pedestrian district**, built beyond the old north wall, with three physical buildings and two public entrances. A market arcade and an old depot are discoverable off-road points. A two-loop promenade has real supporting collision aligned with its dashed map paths. Vehicle routing stays on the original network and the map labels these destinations “on foot.” The expanded full-city overview includes the quarter; existing world-to-map contracts and 42 drivable roads are unchanged.

Headless Godot 4.7.2 gate: 235 dedicated geometry/map/discovery checks; the city map, route and living-city regressions also passed in a selective checkout. Required before release: rendered walk/camera verification, an Android device pass and traffic/driving expansion. No merge or deployment.

The future second district and new car-capable links are separate work, not represented as completed.

## C1 checkpoint: distinct street-car shells

Compact, family saloon and fleet-notchback lower bodies replace the flat chassis cube. The engine shares one cached mesh per variant, uses curved wheel-arch trim, and keeps original collision, wheel centers, attachment points and lighting. The stable first lane selects each profile without adding save fields. The vehicle visual contract and 290 dedicated geometry/orientation/cache assertions passed in Godot 4.7.2. Driver-eye visual review, physical-device pacing and larger drivable connections remain open.
