# Civic Chaos: city access and driving polish

Base: Riverfront review revision `e6c4d39`. Do not change the player model,
campaign progression, published app, or saved civic credit IDs.

1. **Fix entrances and wayfinding.** Test real player movement from street to
   interior, not just a point placed beyond the door. Make Community Garden a
   permanent destination with an open route. Add a city-side approach to
   Riverfront Park and Station Mall while retaining their waterfront entrances.
   Show the walking approaches on MAP and keep parking/walking instructions
   distinct from road routing.
2. **Improve vehicle behavior.** Reproduce handling and traffic movement in
   Godot. Test acceleration, steering, braking, collisions and clearing the
   lane using the existing controls. Preserve emergency and pedestrian lessons.
3. **Give city blocks an identity.** Fill selected blank lots and vary
   rooflines, building types and storefronts. Preserve sidewalks, crossings,
   gardens, route clearance and a sensible mobile draw budget.
4. **Integrate and test.** Run street-to-interior movement checks, road and city
   topology checks, review behavior of all six Riverfront activities, and rebuild
   the side-by-side signed test APK. Check Android packaging without claiming
   a physical-device playtest that has not occurred.
