# Meepso Cursor

A white dot replaces your Mac's pointer, and Meepso follows it around.

![Meepso walking, running, playing and sleeping](docs/meepso.gif)

Meepso is a real dog: a shaggy cream doodle with apricot patches down her back, a pink nose and hazel eyes behind her fringe. Here she is a live 3D model, made from pictures of her. Your screen is the ground, seen from above, and she chases the dot across it, always from behind.

![Meepso from six sides](docs/meepso.png)

| You | Meepso |
|---|---|
| Move slowly / quickly | Walks / gallops, with her tongue out after 5 seconds without a stop |
| Click | Bows down and boops the dot |
| Drag | Takes the dot in her mouth and tugs |
| Right-click | Says "woof!" |
| Shake the pointer | Gets dizzy |
| Stop | Stands and wags her tail. After 5 seconds she sits down, and after 10 she goes through your chosen idle activities in a random order, then sleeps on her back with her legs in the air at nap time (5 seconds to 30 minutes) |
| Leave the mouse alone, to type for example | Runs to a corner or edge you choose, after a time you choose, and idles and sleeps there until you move (off until you pick a spot) |
| Or let her roam | Strolls or sprints about the screen or round its edges for 5 seconds, this way and that, does an idle activity, wanders on, and so by turns until nap time. **Edge width** sets how wide the edges are, and shades them on your screen while you change it |
| Click with her set further from the dot | Pounces on the spot you clicked in one leap, finishes there even if the dot moves on, then goes back out |
| Move again | Wakes with a start |

## Install

Needs macOS 13 or later and Metal graphics, on Apple silicon or Intel.

1. Download **MeepsoCursor.zip** from the [latest release](../../releases/latest) and unzip it.
2. Move **Meepso Cursor** to Applications and open it. macOS blocks it the first time, because the app isn't notarized by Apple.
3. Go to **System Settings > Privacy & Security**, scroll down and click **Open Anyway**.

You only do this once on each Mac. It needs no special permissions.

**Or build it yourself**, which avoids the warning. It needs Apple's Command Line Tools (`xcode-select --install`). In a copy of this repository, run:

```bash
scripts/install.sh
```

## Customize

Open the app to get the customize window, with tabs for Meepso, Dot, Wearables, Props, Vehicles, Idle, Trails and More, and a live preview. Changes apply straight away. Closing the window leaves her running.

![The customize window](docs/window.png)

The 🐶 menu in the menu bar has **Customize…**, Pause, Mute Sounds, Quit and shortcuts for the most common choices.

## What's in it

Fifty of everything (fifty-one wearables and idle activities), and five skins for every wearable, prop and vehicle:

| | |
|---|---|
| Wearables | 3D glasses, angel wings, antlers, backpack, baseball cap, beanie, bell collar, beret, bow tie, bunny slippers, butterfly wings, cape, chef hat, cowboy hat, crown, dragon wings, eye patch, flower crown, flower lei, fried egg, graduation cap, hair bow, halo, hard hat, headphones, heart glasses, jester hat, jetpack, medal, monocle, mushroom cap, necktie, party hat, pearl necklace, pirate hat, propeller cap, pumpkin hat, rain boots, roller skates, round glasses, santa hat, scarf, ski goggles, sneakers, sombrero, strawberry hat, sunglasses, top hat, unicorn horn, viking helmet, wizard hat |
| Props | Assault rifle, baguette, banjo, baseball bat, battle axe, boba tea, boomerang, bouquet, bubble wand, butterfly net, camera, candy cane, crossbow, fishing rod, foam finger, frying pan, golf club, guitar, hammer, handgun, heart balloon, hockey stick, ice cream, katana, knife, lantern, laser sword, lollipop, magic wand, magnifying glass, maraca, microphone, paintbrush, pencil, pickaxe, pirate flag, rocket launcher, rubber chicken, saxophone, scythe, shovel, spyglass, sword, tennis racket, torch, trident, trumpet, umbrella, water blaster, wrench |
| Vehicles | Banana car, bathtub, bicycle, biplane, blimp, boat, broomstick, bulldozer, bumper car, cloud, convertible, fire truck, go-kart, golf cart, gondola, helicopter, hot air balloon, hoverboard, ice cream truck, jeep, jet, jet ski, kayak, Lamborghini, magic carpet, monster truck, motorcycle, paper plane, pirate ship, police car, pumpkin carriage, race car, rocket, rubber duck, school bus, scooter, shopping cart, skateboard, sleigh, snowboard, snowmobile, spaceship, steam train, submarine, surfboard, swan boat, tank, taxi, tractor, UFO |
| Dot colors | White, gray, black, red, orange, yellow, lime, green, mint, sky, blue, purple, lilac, pink, hot pink, or any color you pick |
| Dot icons | Avocado, banana, bee, bubble tea, burger, cactus, cake, candy, carrot, cherries, chick, coffee, cookie, crab, cupcake, daisy, donut, egg, fries, frog, gem, gift, goldfish, grapes, ice cream, kitten, ladybug, lemon, lollipop, moon, mushroom, octopus, orange, panda, peach, penguin, pineapple, pizza, planet, puppy, rainbow, rocket, smiley, snowman, strawberry, sun, sushi, tulip, UFO, watermelon |
| Idle activities | Apple tree, arcade, ball, basketball, beach day, bench press, birthday cake, bowling, bubble bath, butterfly, campfire, Christmas tree, crystal ball, dance, DJ booth, drum kit, ducklings, fetch, fireworks, garden, good book, grand piano, honey and bees, hula hoop, jack-in-the-box, juggling, jump rope, kite, laptop, movie night, painting, paper plane, picnic, pizza, pond, present, puddles, pumpkin carving, rocket launch, rocking horse, sandcastle, snack, snowman, soccer, stargazing, tea party, toy train, trampoline, treasure hunt, tree swing, wishing well |
| Footprints | Bare feet, bear paws, bird feet, bones, boots, bunny tracks, butterflies, candy, cherries, cookies, crowns, diamonds, dinosaur, donuts, elephant feet, fish, flames, flowers, frog feet, ghosts, goose feet, hearts, high heels, hooves, ladybugs, leaves, lemons, lightning, lucky clovers, moons, mushrooms, music, paws, pixel hearts, planets, puddles, pumpkins, seashells, shoes, ski tracks, skulls, smileys, snowflakes, stars, strawberries, sunflowers, suns, tire tracks, tulips, watermelon |
| Contrails | Balloons, bees, bubbles, bumble stripes, butterflies, candy, candy cane, cherries, clouds, coins, confetti, cookies, cotton candy, cupcakes, diamonds, donuts, feathers, fire, fish, galaxy, ghosts, hearts, ice cream, ice slide, ladybugs, lava, lemons, lightning, liquid gold, love letters, lucky clovers, moons, music, neon, northern lights, ocean wave, paper planes, pastel rainbow, petals, planets, presents, rainbow, seashells, smoke, snow, sparkles, stars, strawberries, sunflowers, suns |

The dot also comes in fifty shapes, in any color: apple, bear, bell, bolt, bone, bunny, burst, butterfly, chevron, circle, cloud, clover, club, crescent, cross, crown, diamond, fish, flame, flower, gear, ghost, heart, hexagon, hourglass, house, kite, kitty, leaf, music note, octagon, paw, pentagon, pill, plus, ring, semicircle, shield, six-point star, snowflake, spade, sparkle, square, squircle, star, target, teardrop, trapezoid, tree and triangle.

She wears one thing in each place: head, eyes, neck, back and feet, plus one prop and one vehicle. Whatever she holds is put away while she does something else, like playing the piano. Props and vehicles bring their own thing to do when you stop moving.

The dot turns into a bar over text, grows over links, and becomes an arrow on window edges and corners you can pull.

## Add your own accessory

Under **More**, click **Open Art Folder**. In `Accessories`, make a folder with a transparent image and an `accessory.json`, then click **Reload Art**. It shows up under **Wearables**.

```json
{ "name": "Flower", "socket": "head", "anchor": [0.5, 0.95], "scale": 0.25 }
```

- `socket`: where it goes: `head`, `eyes`, `neck` or `back`
- `anchor`: the point in the image that sits there, as `[across, down]` from the top-left corner
- `scale`: its height compared with Meepso

## Good to know

- Hiding the real pointer relies on an undocumented macOS feature, so a future macOS update could break it. You would then see both pointers.
- If she is ever in the way, pick a corner or edge under **Idle > Get out of the way**, set **Distance from the dot** under **Meepso**, or choose **Pause** in the menu. Quitting always brings the normal pointer back.
- After a minute without the mouse she is drawn less often, and with the screen off or locked not at all, to save power.
- `scripts/check.sh` runs every behaviour offline and saves pictures to `build/demo`.
- Meepso's 3D model is in `Resources/Models` and is bent by `Sources/Model.swift`; her joints and movement are in `Sources/GooseRig.swift`. The code grew out of an app about a goose, so some files still carry its name.
- To publish a new version, push a tag such as `v1.2.1`. GitHub builds the app and attaches the zip.
