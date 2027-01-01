# Changes

## 0.3.2

- **Note about a newer version:** at the start of the game one line in the chat tells you when another player has a newer version of Guildon Groups. A switch in the options turns it off.

## 0.3.1

- **Shared Don library:** updated to the current version of the Don addons (number fields in the options, tidier option pages).

## 0.3.0

- **Requests as cards:** every request is a card with the dungeon or zone picture, a large title, who posted it and when, a green level plate and the time left. Two cards side by side when the window is wide enough; the picked card glows gold.
- **The group at a glance:** under the list, five big places for tank, healer and three damage dealers. Taken places show the race picture and the name in the class colour, free ones say what is sought. Above them "Group: 2/5" with a bar in five parts. In a narrow window the group stays in the card on the right.
- **Headers with their number:** "My requests (4)".
- **Test toast:** `/gng toast` shows a sample card, to see how toasts look and sound. It sends nothing.
- **Tidier:** every row of the request form has the same left and right edge, time and number as wide as the rest; the buttons on a toast share its width, and in the game's look the toast closes with the game's red X.
- **Do not disturb** is a check box now (the game's own in the game's look).
- **Shorter dungeon list:** the request form lists the dungeons and raids for your level; its last line "Show all" lists every one, and back.
- **Reminder:** the card "Starts in 15 min" has a Close button next to Show.
- **Many requests:** when the cards no longer fit the list, each card shrinks to one line with a small picture, the title, the level and the time left; with room again they grow back.
- **Group count on every card:** "Group: 1/5" for a dungeon, players wanted plus the creator for the rest ("Group: 3/10"), green when full.
- **Invitations accepted by themselves:** when you said I'm in and the request's creator invites you, you join at once (option, on by default). Invitations from anyone else ask as before.
- **List and card side by side** also in a middle-sized window; the card lies over the list only in a narrow one.

## 0.2.4

- **Error on system messages fixed:** some system messages of the game arrive as protected text that addons must not read. Guildon Groups tried to read them for "has gone offline" and raised an error (Comm.lua:115). It now skips such messages.

## 0.2.3

- **Smoother play:** the guild roster is read in small slices over several frames, so a large guild no longer causes a short stutter.
- **Pictures for the new instances:** Krol'dok Stronghold, The Drowned City, Blackmaw Hold, Alcaz Prison, The Shaper's Terrace and Manor Mistmantle now have a dungeon picture in the lists and requests.
- **My role:** the role in a request is explained in a tooltip ("Only for this request. Your specs stay as they are."), and your own request shows a hint when the role differs from your specs.
- **Options in their own window:** the options button, the gear, `/gng options` and the minimap menu open only the Groups options window. The game's AddOns list keeps a single button that leads there.
- **Tabs and list headers in the game's look**, and "1 request" in the singular.

## 0.2.2

- **Quest by its ID:** a quest request can name any quest by its ID or a quest link, also one that is not in your log.
- **For my level first:** the list starts with the filter "For my level"; "All" is one click away and stays when you choose it.
- **Close button:** the red X of the request form and the window reacts on its whole face (the title bar covered its left edge).

## 0.2.1

- **Zone map:** a request for questing in a zone shows the zone's world map on top of its card, and a piece of it in the list.
- **Quest requests:** the list, the toast and the card say whether the quest is in your quest log or you already did it.
- **Toasts for raids:** raids have their own switch, apart from dungeons; every kind of request can be switched off on its own.
- **Card:** the creator's name is no longer cut off; online or offline stands in the line under it.

## 0.2.0

- **Your roles:** set the role of your first and second spec (window and options, per character). "I'm in" offers the roles that still have a place.
- **Toasts only with a place for you:** a dungeon group has one tank, one healer and three damage dealers; without a free place for one of your roles there is no toast (switch in the options). Raids and all other requests always count.
- **Pictures:** the race picture and class symbol next to every name in the group, the toast and the list; the game's dungeon pictures in the dungeon choice, the list and the card; role symbols.
- **Light on data:** race and sex travel as two or three characters inside the data that is sent anyway, no extra messages.

## 0.1.0

- **First version:** a group finder inside the guild. Post a request for a dungeon or raid, questing in a zone, a quest from your log, an item or anything else, for now or for a day and time.
- **Toasts:** members whose level suits get a small card with "I'm in". Dungeons count from 3 levels under to 12 levels over the last boss. One switch per category, a level rule, sound, chat line, and "Do not disturb" (/gng dnd).
- **Joining:** "I'm in" with your role; the creator sees who is in and invites everyone with one click.
- **The group at a glance:** tank on top, healer second, damage dealers below, names in class colours; a dungeon shows its free places.
- **No stale requests:** "now" runs out after 45 minutes, planned requests 2 hours after their time, and your dungeon request closes when you enter an instance. Planned requests remind you 15 minutes before.
- **Guild chat:** one line for members without the addon, if you want it.
- English and German.
