# Meteor Staff

Meteor Staff is a staff-category weapon crafted at Master Tortuga. Foxy's
starting collection currently has its blueprint unlocked and the weapon owned
for playtesting. The recipe costs 250 Gold, 5 Fireflies Tail and 5 Coral.
These costs and the combat values are initial tuning values.

The normal attack costs 60 Stamina and targets the cursor within 8.5 units. It
spawns one meteor after a 0.42-second authored cast, with 3 damage and a
2.3-unit blast radius. Base attack speed is 0.8, critical chance 5% and critical
damage x2. Casting locks movement. Meteor Rain costs 200 Stamina and,
like other secondary attacks, requires and consumes full Chaos. Its 0.45-second
authored cast also locks movement; it then releases 4 to 6
meteors. The first uses the exact cursor position at the end of the cast,
including points beyond the normal attack range. The others fall at randomized
offsets around that point.
At the base 350 SP, five uninterrupted normal casts leave 50 SP for one dash.
Natural recovery starts 1.6 seconds after spending SP, at 20 SP/s, increasing by
5 SP/s each second to a 45 SP/s cap. Repeated casts reset that recovery delay;
Meteor Rain retains its 200 SP cost.
Once released, meteors continue even if the player leaves the attack state.

During casting, a muted pearl-lavender ring shows the normal attack's 8.5-unit
placement range, and a brighter violet ring follows the selected impact point.
Soft halos, orbiting diamonds, broken inner arcs and a warm moving glint give the
rings a magical appearance. The outer gameplay boundaries stay fixed; only the
ornaments move. Animation follows scene time and pauses with gameplay. The target uses the
same cursor calculation and range clamp as the released meteor. Its radius comes
from the actual impact collision shape, including the context's hitbox modifier.
Meteor Rain has no placement range ring because its cursor targeting is unlimited;
its outer envelope adds the 3-unit scatter radius, with an inner ring for one blast.
The preview fades in over 0.12 seconds and fades out over 0.28 seconds on release,
cancellation or execution removal. Presentation lives in `point_attack_preview.gd`
and `point_attack_preview.gdshader`.

Each impact samples the enemy hurtbox layer once at the impact frame. Damage
uses the normal weapon context, including critical strikes, forge modifiers and
combat events. The cast count, spread and interval are editable in
`meteor_rain.tscn`; the radius, impact frame and feedback are in
`meteor_impact.tscn`. The original diagonal flight is preserved. Frame 19 is
the first full ground flash; its authored ground center is at pixel (150, 204)
within a 272 x 232 frame. The Sprite3D offset (-14, 88) places that point on
the world target, matching the hitbox center.

The staff icon is used in inventory and as the skill icon. The cast VFX is authored
in `meteor_charge_vfx.tscn`; the impact burst uses the meteor spritesheet. Foxy holds
the staff on the Spine rig and the charge follows its head; see
[weapon animation](spine_weapon_animation.md). The impact audio currently reuses the existing bow impact sound.
