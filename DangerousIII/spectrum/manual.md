# Reverse Dangerous — Manual

*Dangerous III: Till Death Do Us Portal. ZX Spectrum 48K / 128K / +2 / +3. REVIVE8BIT – 2026 – VASPER.*

![Title screen](docs/img/en/title.png)

## The story

Tasha has wanted a night at the opera since 1791. It's Tuesday, and she finally gets one: a recital by **GP Weird, the sorcerer soprano**, in her own mansion. There are ninety seats and two people.

Her husband, Inspector Thanos, looks up. That chandelier isn't safe, he says. Tasha says shh.

GP Weird hits the high C. The chandelier comes down, the windows go out, and a vortex opens in row F, under seat 13, where a man was sitting. And his hat.

It has left portals all over the mansion, each to another universe. GP Weird can hold them open for as long as she can hold a note. But a portal opens only where there's **danger**, and every universe has a Thanos of its own. Wherever there's a Thanos, there's none left: he's found every trap, and taped it up.

So Tasha, his wife of 313 years, picks up her handbag, and does his life's work **in reverse**.

Immortal. Unimpressed. Missing.

## Loading

**48K**: rewind the tape, type

    LOAD ""

(**J**, then **SYMBOL SHIFT + P** twice), press **ENTER**, and then **PLAY** on the tape. REVIVE8BIT's screen comes first, then the loading picture. After about four minutes GP Weird says **"Here. Stop the tape, then SPACE."** Do that, and there's the menu.

The universes come after it on the tape, in the order Tasha visits them. Each time she goes through a large portal the game asks you to press PLAY, reads the next one, which takes less than half a minute, and asks you to stop the tape again. (Three of the bonuses in between are on the tape too, and shorter.)

**128K, +2, +2A, +3**: choose **Tape Loader** (or **Loader**) and press ENTER, then PLAY. After the picture the game reads everything else, thirteen pieces of it, one after another, and counts them. That's nearly nine minutes in all. Then stop the tape: you won't need it again, however long you play. (From 48 BASIC, a 128K behaves like a 48K.)

If something won't load, the game says so: **"A wrong note"** means rewind a little, and it tries again. **"Not that one"** means that some other part of the tape went by. If it's come too far, rewind; if it isn't there yet, let it play. It passes over whatever it doesn't want.

On a 48K, going back to the menu means finding it on the tape: it's the first thing after the game, some three and a half minutes from the start. Zero the tape counter before you load, and write down what it says when you first stop the tape; the menu's a little before that. After the ending there's nothing to rewind: the menu and the mansion are on the tape again.

**Windows**: unzip the folder and double-click `ReverseDangerousZX.bat`. The emulator, Fuse, is in it, and the tape loads by itself.

**Linux**: run `ReverseDangerousZX.run`. It has the emulator in it as well. In both, the arrow keys work too, **F1** is the emulator's menu and **F10** quits.

## Controls

| Action | Keyboard | Kempston joystick |
|---|---|---|
| Walk left / right | O / P or 5 / 8 | Left / Right |
| Climb stairs and ladders | Q / A or 7 / 6 | Up / Down |
| Go through a portal, large or small | Q or 7 | Up |
| Jump (on a floor) | Q or 7, with left or right to steer | Up |
| Duck (on a floor, hold) | A or 6 | Down |
| Take the tape off a trap, pick something up | SPACE or 0 | Fire |
| Swing the handbag | SPACE or 0 | Fire |
| The Look | M | Second button, if it has one |
| Answer the phone | Up / down to choose, SPACE to say it | Up / Down, Fire |
| Interval (pause) | ENTER or BREAK | |
| Back to the menu (in the interval) | M | Second button |
| Music off / on | S | |
| English / Greek | L | |

5, 6, 7 and 8 are the keys with the arrows on them, and with 0 they're also a **cursor joystick**. A **Kempston** is found by itself, if it's plugged in before loading. From here on, **↑** is Q, 7 or up on the joystick, and **↓** is A, 6 or down.

SPACE does two jobs. If there's somebody in front of her, or something flying at her, it's the handbag. If not, it's the nearest trap.

### The menu

**↑ / ↓** to choose, **SPACE** to pick. Besides starting and a page on how to play, it has the language, the **difficulty**, and the music.

- **Easy.** GP Weird's breath lasts a quarter longer. Each second left over is worth 5 points.
- **Normal.** 10 points a second.
- **Hard.** Her breath lasts about a fifth less, and there isn't a second one. If the other Thanos is next door, he comes to where Tasha is. 20 points a second.

It starts on normal, and stays as you leave it until the machine is switched off.

The first time you start, you're shown how it all began. **M** skips it.

## How to play

![Something in reach](docs/img/en/start.png)

Every universe has twelve traps, and all twelve have been made safe.

1. **Find what's been taped up.** On this machine it's **yellow** until the tape's off, and never once it's live. (There are yellow things that aren't traps, too.) Every so often it blinks. A **?** blinks over Tasha's head when it's within reach.
2. **Take the tape off** with SPACE. Then she tries it, to make sure it works. It does.
3. **Get nine of them live at the same time.** The way out, a large spinning portal, grows to its full size.
4. **Go to the portal and press ↑**, before GP Weird runs out of breath.

It would be easy if there weren't somebody going round making everything safe again.

### The screen

![Shocking. The hair held.](docs/img/en/gag.png)

Everything's in the top two lines.

In the corner is **GP Weird**, singing. As her breath goes she turns the colour of the walls, starting from the chin. Next to her, from left to right:

- **Curlers**, which are Tasha's patience; eight of them, and one can be half gone.
- **Danger**: how many traps are live, of twelve. It turns white when that's enough.
- **Breath**: the clock, in seconds, and a yellow bar of it. In the last thirty the note wobbles, and hurries.
- **The Look**: the white bar. You can use it when it's full.
- The **score**.

The line below is for what people say. When nobody's talking, it shows the **postcards** Tasha has found, and which bar is which.

**The sound.** On a 128K GP Weird has an orchestra. On a 48K she's on her own, and stops for the effects. **S** stops her altogether, but not her breath.

### The twelve traps

![The traps, safe and live](docs/img/traps.png)

On the left as he leaves them; on the right as they should be.

1. **A socket**, taped up. Underneath, a bare wire.
2. **A padlocked grille.** The ferret. It gets everywhere.
3. **A valve.** Wash and set. Mostly wash.
4. **A lamp on a good chain.** It was on a thread.
5. **A door with a guard on it.** A trim, she said. Just a trim.
6. **A cushion.** What's under it isn't.
7. **A press.** Slimming.
8. **A pilot light**, out.
9. **A window pane**, taped. There's a draught. Her mother sends her regards.
10. **A sealed drum.** She knows that smell.
11. **A vent with a grille.** It takes her bag. It gives it back.
12. **A new cable.** The old one had more spring.

Traps don't cost Tasha any curlers. They cost time: a few seconds each, with GP Weird holding the note. Nothing whatever happens to her hair.

He does get carried away. Sometimes what he's taped up is only a chair.

### How a universe ends

![A clean sweep](docs/img/en/report.png)

- **Nine or more live, and through the portal.** The safety report: ten points for each second of breath left (five on easy, twenty on hard), and 1000 more if all twelve are live.
- **Fewer than nine.** The portal's small, but you can squeeze through. It costs **half a curler for each trap you're short**, and there's no bonus.
- **Out of breath, with six or more live.** GP Weird snatches another breath, once. You can go on, but there's no bonus here. Not on hard.
- **Out of breath otherwise**, or **out of curlers**. That's that. SPACE plays the same universe again, with the score you came with and all your curlers; M goes to the menu.

Three curlers come back on the way to the next universe, and there's something to do on the way: see *Between universes*.

## The other Thanos

![The locum, putting things right](docs/img/en/fixing.png)

There's one in every universe, and he's never hers. He goes from room to room, and you'll hear his boots just before he comes in: *clump, clump*.

Any live trap he passes, he deals with the only way he knows: he sets it off, and then he **tapes it up**. He only does it where you can see him: what you've left live in another room stays live. If it takes you below nine, the portal shrinks again.

What stops him:

- **The Look.** Whatever he was in the middle of is off.
- **The handbag.** The same, for longer.
- **Being somewhere else.** He takes one floor of a room at a time.

He starts out in the last room, and isn't in any one of them for long. On hard, whenever he's next door to Tasha, hers is the one he goes to.

## What Tasha can do about it

### The Look

![The Look](docs/img/en/look.png)

313 years of practice. Everybody on her floor, in front of her, however far off, stops where they are for **four seconds**. Then it takes ten to work up another.

### The handbag

![Return to sender](docs/img/en/return.png)

It puts anybody within reach on the floor for **six seconds**. And anything thrown at her goes **back where it came from**: turn to face it, and swing when it's close. That's 200 points.

### Everything else

- **Live traps are live for everybody.** Anyone who walks past one is out for eight seconds, and it stays live. 200 points for each. Tasha knows where she put them.
- **Things thrown at the head: duck. At the feet: jump.** A hit costs **half a curler**.
- **Small portals** come in pairs. Stand in one and press ↑. Where to? You'll see.

## Who else is here

### Her mother rings

![Mrs Eternia](docs/img/en/phone.png)

**Mrs Eternia** has the number in every universe, and rings once in each. There are two answers. The right one is worth 100 points, and she hangs up. The wrong one is worth a long story, and so is silence. GP Weird is holding the note all the while.

### Bambis takes a selfie

![Smile, Auntie Tasha!](docs/img/en/selfie.png)

There's a nephew in every universe, in two of its rooms, dressed for the occasion. If he gets to her, she has to stand there for two seconds. It's online at once, and one of his followers is the local Thanos, who comes straight over. **Jump over him**, or use the handbag. He also stops for the Look, but he posts it.

### The rest

In each universe one of the locals throws things, and somebody usually wants a word. That takes a second or so of your time; you can jump over them, too.

## Between universes

GP Weird has to stop for breath, so on the way to the next universe there's a **bonus**. The clock doesn't run, and nothing in one can cost you a curler. All of it perfect is worth 1000 points, and a curler; or if you'd have all eight anyway, **20 more seconds of breath** in the next universe.

### Lost property

![Lost property](docs/img/en/lost.png)

You fall down the vortex, and his things come up it: hats, sandals, programmes. **What's white is his.** What's yellow belongs to some other Thanos. ← and → to catch the one and miss the other. It's played on the way to BC, to Doctor What, to Star Skirmish and to the last mansion, a little faster every time. 100 points for each of his.

### Smash it!

![Smash it!](docs/img/en/plates.png)

After Goth Town, a taverna. Tasha's on the table, and Bathman and Robbin' are throwing plates. ← and → turn her round, **SPACE** swings the handbag, and **↑ with SPACE** swings it over her head, for the high ones. 24 plates, at 50 points each. If one gets through, the hair holds.

### Thanos here, Thanos there

![Thanos here, Thanos there](docs/img/en/hats.png)

After Doctor What. He's under one of three hard hats, and Bambis moves them about. When they've stopped, stand under the one you think, and press **SPACE**. Five rounds, each quicker than the last, for 100 to 500 points. You may walk along with a hat while it's moving. It helps.

### The flight of Lakis

![The flight of Lakis](docs/img/en/flight.png)

After Star Skirmish. The office is testing a catapult, and Lakis has volunteered. **SPACE** stops the angle, and **SPACE** again stops the power. Three goes, at 10 points a metre, and a bandage each. **A hundred metres** is perfect.

## The universes

In each of the first six there's a **postcard**, in handwriting she knows. It's worth 500 points, and it goes in the second line, under the curlers. It may matter later.

![Arrived. Dark. Damp.](docs/img/en/postcard.png)

### GP Weird's mansion

*Take a number.* Four rooms, to learn in. The usher throws programmes, and the next patient has a knee.

### 1. BC

![Power cut](docs/img/en/dark.png)

*Goth Town. The lights cost extra.* Five rooms. Now and then the power goes, for a few seconds, and there's little to see but what's yellow: the traps that are still taped up, and her hair. The floors are where they were. The **Bath Pole** goes down, and only down. It doesn't stop on the way.

### 2. Martel

![An oven glove](docs/img/en/glove.png)

*Earth 42.* Six rooms. This Thanos is large and purple, and has an oven glove with six fridge magnets. If he walks in on two or more live traps he raises it, and three seconds later **half of them are safe**. The Look stops him. So does a handbag. The rainbow bridge has just been painted: mind how you stop.

### 3. Doctor What

![Don't turn round](docs/img/en/angel.png)

*The TARDY. It's bigger on the inside.* Eight rooms. Three things to know:

- **Sleeping Angels** move only while she's facing the other way. One that catches her sends her back to where she came into the room.
- **Dulleks** hate stairs.
- **Time hiccups.** Five seconds run backwards, and Tasha with them. The breath comes back, but a trap she'd just set off never happened. She keeps the points.

### 4. Star Trip

![Trebles](docs/img/en/trebles.png)

*The USS Free Enterprise. To boldly go, and ask for directions.* Six rooms.

- **The ship gets hit**, and everybody slides the same way.
- **Trebles** are small and furry. One long note from GP Weird, and there are twice as many. They slow Tasha down; the handbag clears a path.
- **Red Jumpers** go looking for live traps. Let them.
- **The transporter** is a pair of small portals. Her handbag gets there first, and whoever was standing there wishes it hadn't.

### 5. Star Skirmish

![He missed](docs/img/en/norm.png)

*The Debt Star. Nobody has ever finished paying.* Six rooms. **Norm Troopers always miss.** Stand still, and whatever they fire goes past. Dodge, and it may not. And the **Farce** is with her: here, once in each room, the Look also takes the tape off the nearest trap ahead of her on her floor. It takes no time at all.

### 6. Christmas

![The post room](docs/img/en/letter.png)

*The North Pole. It's always the 24th.* Six rooms, all of them closed for safety. There's **ice** to slide on, and the elves have **snowballs**. **Chimneys** go down like the pole, and up as well: stand in the fireplace and tap ↑. Somebody's old letter is still in the post room.

### 7. The mansion, reversed

![Left is right](docs/img/en/flat.png)

Five rooms, the wrong way round, and some faces she's seen before. GP Weird is tired. Every so often she goes **flat**: the colours turn green, and **left is right** until she finds the note again.

### And then

![Seven](docs/img/en/lineup.png)

Seven inspectors, in the same hard hat. One of them is hers. Walk along the line and give them the Look; whoever she's standing at is in the corner, in GP Weird's place. **Watch his face closely.** When she's sure, SPACE.

If it's the wrong one, she'll find out what living with him is like, and you can choose again. How it ends for the right one depends on the postcards, and on whether she ever had to squeeze.

## Scoring

| | Points |
|---|---|
| Trap made live | 100 |
| Somebody walks into a live trap | 200 |
| Return to sender | 200 |
| The right answer for her mother | 100 |
| Postcard, or the letter | 500 |
| **At the portal, with nine or more live, on the first breath:** | |
| Breath | 10 per second left (easy 5, hard 20) |
| All twelve live | 1000 |
| **Between universes:** | |
| His hat, sandals or programme | 100 |
| A plate | 50 |
| The right hat | 100, 200, 300, 400, 500 |
| Lakis | 10 a metre |
| Any of them, perfect | 1000 |

The best score is shown under the menu until the machine is switched off.

## Tips

- He does one floor at a time. When you hear boots, see which one he takes, and be on another.
- Leave the traps near the portal until last. The less time they're live, the less time he has.
- If he's bent over a trap, there are nearly two seconds to do something about it.
- Nine will do. The other three are for when there's breath to spare.
- Save the Look. A handbag needs no working up.
- Start with the traps on somebody's floor. When they find one, that's 200 points and eight quiet seconds.
- Two short is one curler, and three come back. Sometimes it's worth squeezing.

## Credits

**Reverse Dangerous** (Dangerous III), for the ZX Spectrum — REVIVE8BIT – 2026 – VASPER.

Sung by GP Weird, all of it: the Queen of the Night's aria, *The Magic Flute* (Mozart); Prince Orlofsky's song, *Die Fledermaus* (Johann Strauss II); *Ride of the Valkyries* and the Sailors' Chorus from *The Flying Dutchman* (Wagner); the Barcarolle, *The Tales of Hoffmann* (Offenbach); the Soldiers' Chorus, *Faust* (Gounod); "Brother, come and dance with me", *Hansel and Gretel* (Humperdinck); *La donna è mobile*, *Rigoletto* (Verdi). And between universes, the Toreador Song, *Carmen* (Bizet); the gallop, *William Tell* (Rossini); and the *Flight of the Bumblebee*, *The Tale of Tsar Saltan* (Rimsky-Korsakov). The arrangements, and what's missing, are our own.

A parody. None of the people in it are anybody else's.
