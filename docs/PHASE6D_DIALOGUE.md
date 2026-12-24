# Phase 6d dialogue, for review

**Status:** draft, waiting for Tim. None of this is in the game yet.

317 lines, about 5900 words. How it all works is in `PHASE6D_PLAN.md`.

**To review:** reply with the code in `grey` and your wording, for example "`mar_tea` thanks: ...". For lines without a code, the guest and the line are enough. If nothing needs changing, "all fine" is enough.

This page is written by `tools/story_sheet.py`. Changes go into `data/guests.json` and `data/dialogue_f_stories.json`, not here.

**Contents:** 1. Returning-guest stories. 2. New guests. 3. The regulars. 4. Candidates. 5. Rumours.

---

## 1. Returning-guest stories

### Ivy Penhallow: "The Honeymoon Room"

#### Visit 1

- **Arrives:** "Ivy Penhallow. I've stayed here before, dear, though you wouldn't remember. You weren't born, and the wallpaper was yellow."
- **If this visit is a second try:** "It's Ivy, dear. I've come back for my spectacles. I expect the hall's still got them."

| Request | They ask | When it's done | If it's missed |
|---|---|---|---|
| **Find: her spectacles**<br>`ivy_spectacles` | "I've put my spectacles down somewhere in the Grand Hall. I was looking up. You do look up in there, don't you?" | "There you are. And there it all is again. The ceiling's lower than I remember. Or I was taller. I was in love, it does that." | - |
| **A blanket**<br>`ivy_blanket` | "Might I have a blanket? The sea gets into a room by nine o'clock. It always did." | "Thank you, dear. William used to take all of ours. I never managed to be cross about it." | - |

Leaving, with `ivy_spectacles` done:

> **Ivy Penhallow:** "I came here once with my husband. Room 101, fifty years ago. We'd been married a day and a half, and he'd been seasick for most of it."
>
> **Ivy Penhallow:** "There was a candle lamp by the bed, and a picture of the sea on the wall, because we couldn't afford the rooms with a view of it. If I came back, do you suppose it could look like that again? Only if it's no trouble."
>
> *She writes herself into the ledger for a week from now, in small round letters. Room 101. A candle lamp, and the seascape.*

Leaving without it (they come back to try again):

> **Ivy Penhallow:** "They'll turn up. Everything does, in a house like this. I'll come back for them in a week or so. It's a good excuse, and I haven't many left."

#### Visit 2

- **Arrives:** "It's only me, dear. I've been telling myself all the way over that it wouldn't be ready, so I wasn't to be silly about it. Is it ready?"
- **If this visit is a second try:** "Only me again. I've stopped telling myself anything on the way over. I just look at the water."

Shown to Room 101 with the candle lamp and the seascape:

> *She stops in the doorway of Room 101 with one hand on the frame. The candle lamp is lit. The sea is on the wall. For a moment she stands very straight, like someone hearing her name read out.*
>
> **Ivy Penhallow:** "Oh, you've done it. You've done it exactly. He'd have said the picture was crooked. It was always crooked. It was the wall."

Any other room, or Room 101 not set up:

> **Ivy Penhallow:** "It's a very nice room. It isn't ours, though, is it? Don't fret. I'll come back, and we'll try again. I'm good at waiting. It's only sitting down with your coat on."

| Request | They ask | When it's done | If it's missed |
|---|---|---|---|
| **Find: initials in the window frame**<br>`ivy_initials` | "There's something I want to know, and I can't bend to look. He cut our initials in the window frame, down low, with a butter knife. Would you see if they're still there?" | *Low on the window frame, under several coats of paint, your thumb finds it before your eyes do: W.P. and I.P., and a heart that came out as a potato.*<br>Then: "A potato! He swore it was a heart. He swore it for forty-four years." | - |
| **A cup of tea**<br>`ivy_two_cups` | "Tea for two, if you don't mind. I know. I'll only drink the one." | "That's right. One there, and one here. Thank you, dear." | - |

Leaving, with `ivy_initials` done:

> **Ivy Penhallow:** "I slept right through. I haven't done that since he went. Next time, I think I'd like to have my tea on the shore. There's a bench. There was always a bench."

Leaving without it (they come back to try again):

> **Ivy Penhallow:** "No sign of them? Then somebody's painted it over, or I dreamt it. Let me come and ask you once more, in a week."

#### Visit 3

- **Arrives:** "I've brought my good hat. The one with most of a bird on it. If I'm to sit on a beach at my age, I'd like to be visible from the lighthouse."
- **If this visit is a second try:** "Good hat, second attempt. The bird's beginning to look tired. So am I, but only from the boat."

| Request | They ask | When it's done | If it's missed |
|---|---|---|---|
| **Join them: tea on Ned's bench at dusk**<br>`ivy_bench` | "Would you bring a cup of tea down to the shore at dusk? I'll be on the bench. Any time after five. You can't miss me, I've brought the hat." | The bench scene, below | "I had my sit. It was a lovely evening and nobody came, and that's what benches are for. I'll try you again in a week or so." |

The scene for `ivy_bench`:

> *Ned's bench, the tide talking to itself, and the hotel lit up on its cliff like something in a shop window. Ivy takes the cup in both hands and doesn't drink it for a while.*
>
> **Ivy Penhallow:** "We sat here the last morning. He asked what I wanted to do with my life, as if it were a thing you could order. I said, this. He said, what, the bench? I said, yes. The bench."
>
> **Ivy Penhallow:** "I've been looking for that room for years, you know. I thought it was the room I missed. It was only somebody going to the trouble."
>
> *She finishes the tea, though it must be stone cold. Up on the cliff one of your windows goes dark, and another one lights.*

Leaving, with `ivy_bench` done:

> **Ivy Penhallow:** "I want you to have this. It's the two of us on your front steps, squinting. It's been in a drawer, and he hated drawers. Put it up somewhere warm."

Leaving without it (they come back to try again):

> **Ivy Penhallow:** "Next week, then, dear. The bench isn't going anywhere, and nor's the hat."

#### Extra: once you have read the bottle letter to "Mother"

> **Ivy Penhallow:** "A bottle? With a letter to Mother in it? Oh, good heavens. That was me. Ten years after the honeymoon. I came over for the Lantern Ball, just the one night, and then the boats stopped."
>
> **Ivy Penhallow:** "I threw it off the quay at four in the morning, because there was nothing else to do. She never had it, of course. She'd have been furious about the postage. May I keep it?"
>
> *You fold the letter into her glove. She doesn't read it. She only checks, twice, that it's still there.*

### Theo Lark: "First Holiday"

#### Visit 1

- **Arrives:** "Is this the Hollow Hotel? Good. Sorry. I've never stayed in a hotel. Do I sign something? I've brought my own pen, in case."
- **If this visit is a second try:** "Hello. It's Theo, with the pen. I thought I'd have another go at sleeping here. I've been practising at home."

| Request | They ask | When it's done | If it's missed |
|---|---|---|---|
| **Wake-up call**<br>`theo_wake` | "The boat goes at nine. If I miss it I'll miss Monday, and if I miss Monday I don't know what happens. Nobody ever has. Could you knock for me? Any time from seven." | "I'm dressed! I've been dressed since four. But I didn't trust it until you knocked." | "I'd have slept through the end of the world. I nearly did. They're holding the boat for me. The deckhand says he's seen worse." |
| **A newspaper**<br>`theo_paper` | "Could I have a newspaper? I'd like to check the world's still going without me. I know it's only been since lunch." | "It is. It's going fine. I can't tell whether I'm relieved." | - |

Leaving, with `theo_wake` done:

> **Theo Lark:** "I did it. One whole night. I'd like to do it again, if that's allowed. Is there a limit?"

Leaving without it (they come back to try again):

> **Theo Lark:** "I'll try again, if you don't mind. I think I was holding my breath the whole time."

#### Visit 2

- **Arrives:** "It's me. Theo. With the pen. I've told the office I'm at the dentist. I feel like a pirate."
- **If this visit is a second try:** "The office thinks I've got terrible teeth. I'm going outside this time. I've decided."

| Request | They ask | When it's done | If it's missed |
|---|---|---|---|
| **Advice: where to spend the afternoon**<br>`theo_afternoon` | "I've a whole afternoon and no plan. I've never had the one without the other. Where would you send somebody who doesn't like a fuss?" | See the answers below | "I stayed in and read the fire notice. It's very well written. Next time I'll be braver." |
| **A pastry**<br>`theo_pastry` | "Could I have something from the cafe? I walked past twice. There was a queue, and they all seemed to know each other." | "It's still warm. Did you have to talk to anyone? You're very brave." | - |

Answers to `theo_afternoon`:

- The cafe. You'd meet the whole town. → "The whole town? At once? I was hoping for rather less town than that."
- The Grand Hall. It's very impressive. → "I'd only stand near the wall and apologise to it. Is there anywhere with less ceiling?"
- The antique shop. It's full of curiosities. → "What if I broke one? I'd have to live here until I'd paid it off. Somewhere with nothing to knock over, perhaps."
- **Right.** The Shore. Nobody will ask you anything. → "Nobody? Not even what I'm for? I'll go now, before I talk myself out of it."

Leaving, with `theo_afternoon` done:

> *He came in last night with wet shoes, a bucket that isn't his, and a great deal to say about herring. Nell Gannet, it turns out, had asked him to hold something for a moment. He'd held it until dark.*
>
> **Theo Lark:** "She says I've got good hands for it. Nobody's ever said that. At the office they say I've got a good hand, meaning the writing. It isn't the same at all."

Leaving without it (they come back to try again):

> **Theo Lark:** "I'll come back. I got as far as the front step, and it was very nice out there."

#### Visit 3

- **Arrives:** "I've come for one night, and I've brought everything I own. It's the same suitcase. That's what settled it, really."
- **If this visit is a second try:** "I've still got the letter. I've crossed out the apology. It's much shorter now. It's nearly rude."

| Request | They ask | When it's done | If it's missed |
|---|---|---|---|
| **A letter to post**<br>`theo_letter` | "It's to my office. It says I'm not coming back. It took eleven drafts, and in the end it was one line. Would you post it for me? If I hold on to it I'll correct it." | "It's gone? On the boat? Then I'm not on it. That's the first boat I've ever missed on purpose." | "It didn't go. No. Good. I mean, not good. I'll ask you again in a week. It'll give me time to cross out the apology." |

Leaving, with `theo_letter` done:

> **Theo Lark:** "I'm starting at the stall tomorrow. Nell says I can have the late shift, since I'm the only man on the island who likes being left alone with a herring. Would you have this? It's the ferry times. I shan't need to know them any more."

Leaving without it (they come back to try again):

> **Theo Lark:** "One more week at the office, then. I can do a week. I've done six years of them."

#### Afterwards, at the fish stall

> **Theo Lark:** "Theo Lark, fish. I've kept the hat. Nell says the gulls respect it."

> **Theo Lark:** "People ask me what time the last boat is, and I've stopped knowing. Isn't that marvellous?"

> **Theo Lark:** "I sold a herring to a man from my old office. He didn't recognise me. He said I looked well."

### Harold Pike: "The Island Guide"

#### Visit 1

- **Arrives:** "Me again. I've started writing something. Don't laugh. It's a guide to the birds of Hollowwick. So far it has one chapter, and the chapter is gulls."
- **If this visit is a second try:** "Still on chapter one. I tried drawing the feather from memory. It came out as a fern."

| Request | They ask | When it's done | If it's missed |
|---|---|---|---|
| **A gull feather**<br>`har_feather` | "I need a gull's feather for the front page. A whole one. The tideline's the place to look, and my knees aren't up to it." | "Oh, that's a good one. Left wing. I'll draw it tonight, before the damp gets at it." | - |
| **A cup of tea**<br>`har_tea` | "Tea, if the kettle's on. Drawing is thirsty work." | "Perfect. I've drawn it twice, and once it even looked like a bird." | - |

Leaving, with `har_feather` done:

> **Harold Pike:** "The feather's in the book, pressed flat. If you see any bird on this island that isn't a gull, write it down for me. I'll be back in a week or so."

Leaving without it (they come back to try again):

> **Harold Pike:** "Never mind the feather. There'll be other gulls. There are always other gulls. I'll try again in a week."

#### Visit 2

- **Arrives:** "Chapter two. The sea birds feed at dawn, I'm told, off the end of the point. I have never once in my life been awake at dawn."
- **If this visit is a second try:** "Chapter two, again. I've bought an alarm clock. I slept through that as well."

| Request | They ask | When it's done | If it's missed |
|---|---|---|---|
| **Wake-up call**<br>`har_wake` | "Would you knock for me in the morning? Any time from seven. Knock as though the house were on fire. I've slept through worse." | "I'm up. I'm up! What's the tide doing? Never mind, I'll go and ask it." | "Slept till half past nine. The birds managed without me. I expect they usually do." |
| **A candle**<br>`har_boots` | "A candle, so I can see to find my boots. I've lost one already, and I haven't left the room." | "There it is. On the other foot." | - |

Leaving, with `har_wake` done:

> **Harold Pike:** "Cormorants. Two dozen of them on the rocks off the point, with their wings held out like washing. I stood there till my tea went cold, and I've never been so happy. I think chapter two may write itself."

Leaving without it (they come back to try again):

> **Harold Pike:** "I'll try the dawn again next week, if you'll have me. It isn't as though they're going to stop doing them."

#### Visit 3

- **Arrives:** "It's finished. It's printed. It's rather thin. I'm told that's dignified. The first copy off the boat is yours, only I haven't signed it yet."
- **If this visit is a second try:** "I've still got your copy. I've been carrying it about. People keep asking if it's a pamphlet."

| Request | They ask | When it's done | If it's missed |
|---|---|---|---|
| **A candle**<br>`har_sign` | "A candle, if you have one. I know. It's what I asked for the first night, when I only wanted to be left alone with a book. I'd like to sign this one by it." | "'For the keeper of the Hollow Hotel, who found the feather and knocked.' There. I'll leave it at the desk for you. I'm no good at giving things to people's faces." | - |

Leaving, with `har_sign` done:

> **Harold Pike:** "Page eleven is your roof. The gulls on it, I mean, but there's a good bit of roof. People will come and look, you know. The right sort. The quiet sort."

Leaving without it (they come back to try again):

> **Harold Pike:** "It'll keep. It's only a signature. I'll bring it back in a week, and my good pen."

---

## 2. New guests

Ivy and Theo's everyday lines are here too. Ivy still visits after her story ends. Theo doesn't, because he works at the fish stall.

### Ivy Penhallow

New, with a story. A widow in her seventies, brisk about her grief. Likes a **warm** room.

Arriving:

1. "Just an ordinary visit, dear. I've run out of reasons, so I've come without one."

- **You carried the suitcase:** "Set it down anywhere. It's mostly hats. I was told to pack sensibly, so I packed the sensible hats."
- **In the room:** "I'm quite all right, dear. I'm only looking at things."
- **Leaving:** "Thank you, dear. Same time next whenever."

| Request | They ask | When it's done | If it's missed |
|---|---|---|---|
| **A cockle shell**<br>`ivy_shell` | "Would you find me a shell? An ordinary one. I've a windowsill that needs something to do." | "That's the very one. It doesn't know it's special. That's how you tell." | - |
| **A cup of tea**<br>`ivy_one_cup` | "Just the one cup tonight, dear. I find I don't mind." | "Thank you. He'd have let his go cold anyway." | - |

### Theo Lark

New, with a story. A young clerk on the first holiday of his life. Likes a **quiet** room.

- **You carried the suitcase:** "You shouldn't have carried that. It's only shirts. I counted the days and brought a shirt for each, and then one in case there was an extra day."
- **In the room:** "I've read the fire notice twice. I feel very safe."
- **Leaving:** "Thank you. For the room, and for not minding."

### Dorothea Pembrook

New. A retired piano teacher who hears the pitch of everything. Likes a **warm** room.

Arriving (the first line once, then the others in turn):

1. "Dorothea Pembrook. I taught the piano for forty years, and every one of my girls grew up on the lady who played for somebody who never came. I had to see who finally sent her letter."
2. "I've brought my tuning fork. It isn't a comment. It goes everywhere with me, like other people's umbrellas."
3. "I told my old pupils about this house. Two of them cried and one asked about the rates."

- **You carried the suitcase:** "Careful, there's a metronome in there. If it starts, just let it finish. It sulks."
- **In the room:** "This room is very nearly in B flat. It's the window. Don't touch it, I like it."
- **Leaving:** "Thank you, my dear. Full marks. I don't give those, so don't tell anyone."

| Request | They ask | When it's done | If it's missed |
|---|---|---|---|
| **Sheet music**<br>`dor_music` | "Would you find me some sheet music? Anything, as long as it's been played. I like to see where other people turned the page." | "Look at that, a coffee ring on the andante. Somebody loved this." | - |
| **A cup of tea**<br>`dor_tea` | "Tea, when you have a moment. No sugar. I've forty years of pupils to stay bitter about." | "Perfect. I forgive nearly all of them." | - |
| **Join them: an evening in the ballroom**<br>`dor_evening` | "I'm told there's a ballroom again. Would you open it this evening, just for an hour or two? I don't dance. I want to hear what the room does." | "Did you hear that? The floor gives the low notes back. Somebody built it that way. I wonder what they were listening for." | "No music tonight? Never mind. A quiet ballroom's an instrument too. I stood at the door and listened to it." |
| **Find: her tuning fork**<br>`dor_fork` | "I've lost my tuning fork. I tapped it on the lamp post in the square, to see what note the lamp post was. It's an F. Then I put it down." | "There she is. Still an A. You can rely on an A. It's more than I can say for the lamp post." | - |

### Silas Wren

New. A historian of small places: careful with facts, careless with belongings. Likes a **mysterious** room.

Arriving (the first line once, then the others in turn):

1. "Silas Wren. I write histories nobody reads about places nobody goes. Then I heard about your night porter, and I caught the next boat."
2. "I've found three accounts of the night this place closed, and they all agree. That never happens. It means somebody sat them down first."
3. "I'm only here to check a footnote. I said that last time as well."

- **You carried the suitcase:** "Is it heavy? That's only A to F. The rest of the alphabet is with my sister."
- **In the room:** "Don't tidy that. It's a chronology. That pile is the storm, and that pile is lunch."
- **Leaving:** "I'll send you a copy when it's finished. I've promised that to a great many people. Some of them are still alive."

| Request | They ask | When it's done | If it's missed |
|---|---|---|---|
| **Find: his brown notebook**<br>`sil_notebook` | "I've lost my notebook. Brown, tied with string. I was counting the steps up from the quay and I must have put it down to use my fingers." | "Bless you. Twelve years in there. I'd copied out the important parts, but not the parts I liked." | - |
| **A candle**<br>`sil_candle` | "Another candle, if I may. I've reached the storm night, and I'd rather not read it in the dark." | "Thank you. It's odd. It was the lamps they wrote about, afterwards. Hardly anyone mentions the wind." | - |
| **Find: when the lamps went out**<br>`sil_register` | "There's a storm-night register in your library, and my eyes aren't up to a porter's handwriting. What time does he say the lamps went out?" | *You run a finger down the porter's column. '11.58. Every lamp in the house out at once.' You copy it out for Silas Wren, and then, without quite deciding to, you look up at the lamps.*<br>Then: "Eleven fifty-eight. I'd only ever had it second-hand. It's worse in his own writing, isn't it? He's so careful with the numbers." | - |
| **A cup of tea**<br>`sil_tea` | "Tea, please. And if I start reading aloud, just back away slowly. I never notice." | "Ah. Thank you. Did you know this hotel once returned a guest's umbrella eleven years late? With a note." | - |
| **A letter to post**<br>`sil_post` | "A letter to the county archive. They've ignored nine of them, and I've a good feeling about ten. Would you put it on the boat?" | "Away it goes. Somebody will file it. That's all I ask of anyone, that they file it." | "It's still here? Well. It can wait. Archives teach you that." |

### Agnes Thrale

New. She collects ghost stories and has never once noticed a ghost. Likes a **mysterious** room.

Arriving (the first line once, then the others in turn):

1. "Agnes Thrale. I collect ghost stories. Not to frighten people, there's enough of that about. I heard your piano plays itself, and nobody on the boat could tell me the tune."
2. "I've heard four more about this house since I left. Two were true. You can always tell, they're the dull ones with the weather in."
3. "No need for the good room. The one people complain about, if you've got it."

- **You carried the suitcase:** "You carried it? Most people shake it first, to see if anything's in there. It's only gloves."
- **In the room:** "There's nobody here but me. What a pity. It's a lovely room for it."
- **Leaving:** "Thank you. It was a very restful night. I shall try not to hold it against you."

| Request | They ask | When it's done | If it's missed |
|---|---|---|---|
| **A candle**<br>`agn_candle` | "One candle, please. It isn't for the light. It's so that I'll know if it goes out." | "Thank you. If you hear me say good evening to no one, do leave us to it." | - |
| **Advice: where the cold spot is**<br>`agn_cold` | "Every old house has one cold spot. Don't tell me the tale, just point me at the place. Where would I stand?" | See the answers below | "Never mind. I found a cold spot by myself. It was the window. One does have to check." |
| **Find: her black lace glove**<br>`agn_glove` | "I've dropped a glove. Black lace, left hand. I felt somebody take my arm in the Grand Hall, and I was too polite to look round." | "Thank you. Was it folded? It was? Then it wasn't me who put it down." | - |
| **A cup of tea**<br>`agn_tea` | "Tea, if you'd be so kind. Milk in second. I'm not superstitious about much." | "How lovely. I'll tell you one for that, some day. The one about the tea." | - |

Answers to `agn_cold`:

- Room 103, by the mirror. → "I put my head in. It's warm as toast. Whoever was there has gone home, I think. Somewhere that's still waiting."
- The linen cupboard. → "It smells of lavender and good conduct. No, he isn't cold, whoever he is. Lower down, perhaps."
- **Right.** The old stairwell, off the lobby. → "Oh, that's very good. That's breathing, that is. I shall stand there for exactly one minute, and then I shall go to bed and not think about it."
- The Grand Hall, under the window. → "That's a draught. I know a draught. Think of a door that goes down."

### Basil Crump

New. A food critic, pompous, and completely sincere about pastry. Likes an **elegant** room.

Arriving (the first line once, then the others in turn):

1. "Crump. Basil Crump. You may have read me. I was unkind about a trifle once and it closed a hotel. I'm told your fish was swimming this morning."
2. "I gave you three spoons in print. I've never given three. My readers wrote in to ask if I was ill."
3. "I'm not here to work. I shall just be having dinner. And possibly a small second dinner."

- **You carried the suitcase:** "Gently! That's the good mustard."
- **In the room:** "I'm reading the breakfast card. I've reached the kippers. Don't tell me how it ends."
- **Leaving:** "A very decent table. You may quote me on 'decent'. I don't hand those out."

| Request | They ask | When it's done | If it's missed |
|---|---|---|---|
| **Join them: dinner in the dining room**<br>`bas_dinner` | "I should like dinner. In the dining room, between five and eight, served by somebody who minds whether I enjoy it." | "Hm. Hm! I've written one word in my notebook, and the word is 'again'." | "No dinner? I ate the good mustard with a spoon. We shall say no more about it." |
| **A pastry**<br>`bas_pastry` | "I require a pastry. It's research. It's always research." | "Flaky. Buttery. Gone. I'd like a second opinion, but I've only the one mouth." | - |
| **A fresh fish**<br>`bas_fish` | "I want to take a fish home. From the quay, wrapped in paper, any time before I go. One that's seen the sunrise, if it can be managed." | "Look at the eye on it! That's an honest fish. I'll carry it on my lap." | - |
| **A newspaper**<br>`bas_paper` | "A newspaper, please. I'm in it. Page six. I'd like to be rude about my own photograph." | "There. Look at that. I look like a man who's been handed a trifle." | - |

### Rosalind Kemp

New, first met in 6e. A painter who sees the light before she sees you. Likes a **quiet** room.

Arriving (the first line once, then the others in turn):

1. "Rosalind Kemp. I paint. Somebody told me the old lighthouse was lit again, and I walked out of a lesson. I was the one teaching it."
2. "I've still got your grey on my sleeve. The sea one. It won't wash out, and I've stopped trying."
3. "It's the light, you see. I keep thinking I've remembered it, and then I get home and it's only paint."

- **You carried the suitcase:** "Mind the blue. It's never quite dry. It's been never quite dry since spring."
- **In the room:** "Could you stand there a second? No? It doesn't matter. The door's got a nice face too."
- **Leaving:** "I've left one drying on the sill. It's for whoever has the room next. Tell them not to lean."

| Request | They ask | When it's done | If it's missed |
|---|---|---|---|
| **Driftwood**<br>`ros_driftwood` | "Could you find me a bit of driftwood? I need something to paint that won't ask how it's coming along." | "Oh, it's got a knee. Look. It's sitting down. Thank you." | - |
| **Join them: stand for a painting at dusk**<br>`ros_dusk` | "Come down to the shore at dusk, if you've a minute. I want somebody in the picture, for the scale. You only have to stand there and be about that tall." | "Hold still. There. You're eleven brushstrokes. It's a good likeness, actually. You've got your hotel behind you, and you look as if you know it." | "You'd have been in the corner, about so big. I put a gull there instead. It's very like you." |
| **Sea glass**<br>`ros_glass` | "I'm out of green. Would you look for some sea glass? Not to paint with. To be told off by." | "See? That's what green's supposed to do. Mine's been lying to me for years." | - |
| **A cup of tea**<br>`ros_tea` | "Tea, please. I'll try not to rinse a brush in it. I have before. It was still better than the tea on the boat." | "Thank you. Tea on the left, turps on the right. I'll say it out loud each time." | - |

### Fennimore Gale

New. A birdwatcher and Harold's greatest admirer. He whispers. Likes a **quiet** room.

Arriving (the first line once, then the others in turn):

1. "Fennimore Gale. I've read Mr Pike's book eleven times. It's very short. Is it true he wrote it here? In an actual room?"
2. "I saw a cormorant from the boat. I waved. I know they don't wave back. It was more for me."
3. "I've been outside looking at your roof for ten minutes. It's on page eleven. It's much bigger in life."

- **You carried the suitcase:** "Thank you! It's mostly a tent. You sit in it and pretend to be a bush. I'm told I'm very good."
- **In the room:** "Shh. There's a starling on the gutter, and he's doing your kettle. He's got it perfectly."
- **Leaving:** "Fourteen species and a nice breakfast. That's my best morning since records began. I keep the records."

| Request | They ask | When it's done | If it's missed |
|---|---|---|---|
| **A gull feather**<br>`fen_feather` | "Mr Pike's front page is a gull's feather, left wing. I'd so like one of my own. Would the shore have one, do you think?" | "Left wing! Or right, upside down. Either way I'm going to frame it." | - |
| **Wake-up call**<br>`fen_wake` | "Could you knock for me at dawn? Well, from seven. I want to see the cormorants hang out their washing. That's what Mr Pike calls it." | "Coming! Which way's the sea? No, don't tell me, I can hear it." | "I opened one eye at ten, and there was a pigeon on the sill looking disappointed. We both were." |
| **A packed lunch**<br>`fen_lunch` | "Might I have a packed lunch? Tilly at the cafe does them. Nothing crunchy, please. They hear it." | "Egg, on soft bread. You've thought about this. An apple once cost me a warbler." | - |
| **A library book**<br>`fen_book` | "Is there a library book about owls? I'd settle for one with an owl in it. Even a wise one, in a waistcoat." | "He is wearing a waistcoat! It's quite wrong, and I love him." | - |
| **A cup of tea**<br>`fen_tea` | "A cup of tea, please. I've been lying in a hedge." | "That's got the hedge out of my bones. Thank you." | - |

---

## 3. The regulars

Their first request, first greeting and suitcase line are already in the game, unchanged. Everything else is new.

### Harold Pike

Regular from day 1. Shy and stooped, and funny without meaning to be. Likes a **quiet** room.

Arriving (the first line once, then the others in turn):

1. "Quiet rooms are hard to find these days. I hope yours is one."
2. "Harold Pike, author. I'll never get used to it. A quiet room, if there's one free."
3. "I'm not working. I'm only looking out of a different window."

- **You carried the suitcase:** "Thank you. There are books in there, mostly about other people's quiet rooms."
- **In the room:** "It really is quiet. I'd forgotten what that sounds like."
- **Leaving:** "Thank you for the stay. It was as quiet as I'd hoped."

| Request | They ask | When it's done | If it's missed |
|---|---|---|---|
| **A candle**<br>`har_candle` | "A candle for reading, if you have one." | "Just right. Thank you. I read slowly, so it will last the night." | - |
| **A library book**<br>`har_book` | "Something from the library, if I may. Not birds. I'd like to see what other people do with their evenings." | "A murder at a vicarage. Good heavens. And they call birds vicious." | - |
| **A cup of tea**<br>`har_tea` | "Tea, if the kettle's on. Drawing is thirsty work." | "Perfect. I've drawn it twice, and once it even looked like a bird." | - |

### Margaret Soames

Regular. A widow who knits, says the kind thing, and then says the true one. Likes a **warm** room.

Arriving (the first line once, then the others in turn):

1. "I do like a room that feels lived in. Warm, if you can manage it."
2. "I told my sister about your tea. She said it was only tea. We aren't speaking."
3. "Back again! I've brought my own slippers this time. It's practically moving in."

- **You carried the suitcase:** "Oh, you're kind. My late husband packed this case. I've never had the heart to repack it properly."
- **In the room:** "Don't mind me, dear. I'm only sitting. I'm very good at it."
- **Leaving:** "Thank you for having me. I've made the bed. I know you'll do it again, but I couldn't leave it."

| Request | They ask | When it's done | If it's missed |
|---|---|---|---|
| **A cup of tea**<br>`mar_tea` | "A cup of tea would be lovely." | "Oh, that's better. You warmed the pot. Nobody warms the pot." | - |
| **A blanket**<br>`mar_blanket` | "Would there be another blanket? It isn't cold. I just like the weight." | "Lovely. That's not a blanket, that's good company." | - |
| **Find: her silver thimble**<br>`mar_thimble` | "I've lost my thimble. I was hemming in the lobby, and then I was talking, and now neither of us knows where it's got to." | "My husband gave me that. He said it was the smallest armour in the world. Thank you, dear." | - |
| **A pastry**<br>`mar_pastry` | "I could eat something with jam in. I won't pretend otherwise." | "Two kinds of jam! You spoil people here." | - |
| **A letter to post**<br>`mar_post` | "I've written to my sister. It says sorry on the second page. Would you put it on the boat before I think better of it?" | "Gone? Good. I'd have steamed it open by supper." | "It never went? Then I'll take it myself and say it out loud. That's probably what it was for." |

### Oswin Tate

Regular. Proud and exact, and secretly delighted. Likes an **elegant** room.

Arriving (the first line once, then the others in turn):

1. "I trust the hotel still keeps up appearances."
2. "I am told this hotel has improved. I came to be disappointed, and now I may be disappointed in that as well."
3. "I straightened a picture on your landing last time. I trust nobody has undone it."

- **You carried the suitcase:** "Careful with the corners. That case has been to better hotels than this, and it has never been carried up a hill by the owner."
- **In the room:** "Adequate. That is not faint praise. I have stayed in palaces that weren't."
- **Leaving:** "My compliments to the house. I shall tell three people. I only know three people."

| Request | They ask | When it's done | If it's missed |
|---|---|---|---|
| **A candle**<br>`osw_candle` | "Something to read by, perhaps? A candle." | "Beeswax. Good. One can tell a house by its candles." | - |
| **A newspaper**<br>`osw_paper` | "A newspaper, off this afternoon's boat if you would. Yesterday's news is only gossip." | "Thank you. Dreadful, all of it. I shall read every word." | - |
| **A cup of tea**<br>`osw_tea` | "Tea. In a cup, with a saucer. I don't ask for much, but I do ask for the saucer." | "A saucer. The age of miracles is not past." | - |
| **Find: his gold cufflink**<br>`osw_cufflink` | "I have mislaid a cufflink in the Grand Hall. I was not dancing. I wish that to be quite clear." | "Ah. By the west wall, I expect, where the floor is best. For walking." | - |
| **Wake-up call**<br>`osw_wake` | "Kindly knock at my door in the morning, between seven and nine. I don't oversleep. I simply like to be expected." | "I have been awake since five. Thank you. It was the knock I wanted." | "Nobody knocked. I lay there being perfectly punctual, for no one." |
| **Advice: where to spend an hour**<br>`osw_afternoon` | "I find myself with an hour to spare. Where would you send a man of some refinement?" | See the answers below | "No matter. I walked up and down my own room. The ceiling is perfectly adequate." |

Answers to `osw_afternoon`:

- The Shore, by the rock pools. → "Shingle. In these shoes. Think again, and ask yourself what the shoes would say."
- **Right.** The Grand Hall. The floor has just been polished. → "The Grand Hall. Naturally. I shall walk the length of it and back, slowly, as it was meant to be walked."
- The cafe. Tilly has a snug by the window. → "I have never been snug in my life, and I am too old to begin. Somewhere with a ceiling, I think."
- The antique shop. Ask what's in the back. → "I've no wish to be shown things in the back. I prefer a room that was built to be looked at."

### Clara Dunn

Regular. A writer who'd rather have a good story than a good night. Likes a **mysterious** room.

Arriving (the first line once, then the others in turn):

1. "They say this place has stories. I'd like a room that looks like it has."
2. "I've a page on your lobby and nothing on your cellar. Nobody will talk about the cellar. That's usually how I know where to dig."
3. "My editor says nobody believes in hotels like this any more. I said that's all right, it doesn't need them to."

- **You carried the suitcase:** "You carried it all the way up? There's a notebook in there full of other people's ghost stories. Maybe I'll add yours."
- **In the room:** "Shh. I'm listening to the pipes. If they're pipes."
- **Leaving:** "Eleven pages. I came for one. Don't change anything before I get back."

| Request | They ask | When it's done | If it's missed |
|---|---|---|---|
| **A cup of tea**<br>`cla_tea` | "Tea, please. Strong." | "Strong enough to stand a pencil in. Good." | - |
| **Advice: where to spend an hour**<br>`cla_afternoon` | "I've an hour before the light goes. Where would you send somebody who likes a thing better when it's got a past?" | See the answers below | "Never mind. I followed the cat about instead. It wouldn't be drawn." |
| **A candle**<br>`cla_candle` | "A candle, please. I could use the lamp, but then I'd be able to see what I was writing." | "Perfect. Terrible light. I'll get something true done." | - |
| **Find: page nine of her story**<br>`cla_page` | "I've lost a page. Number nine. I had it in the town square, and then the wind had it. It's the one with the ending on." | "Page nine! Damp, but legible. Oh. It isn't as good as I remembered. Never mind. Now I know." | - |
| **Sea glass**<br>`cla_glass` | "I want a piece of sea glass. Something that used to be a bottle and had a reason. Don't tell me where you found it, I'll make it up." | "Medicine, I think. Somebody got better, or didn't. Thank you." | - |
| **A letter to post**<br>`cla_post` | "This is chapter one, for my editor. Put it on the boat, would you? If I carry it myself I'll turn round on the gangway." | "It's gone? Then it's finished. That's all finished means." | "Missed the boat? Good. I've just thought of a better first line. I always do, at five past nine." |

Answers to `cla_afternoon`:

- The cafe. It's warm, and Tilly talks. → "Warm is for people who've finished their chapter. I want dust. I want something with a ticket on it."
- The Shore. It's quiet down there. → "The sea's old, I'll grant you, but it never writes anything down. Somewhere with labels."
- **Right.** The antique shop, right at the back. → "A whole shop of other people's secrets, with prices on. Oh, you do understand me."
- The Grand Hall, for the ceiling. → "Very handsome. But a grand room only ever tells you what it wants you to know. Somewhere with drawers, I think."

---

## 4. Candidates

Vivienne, Adrian and Morgan keep the one request they each have today, and gain a thank-you line for it. Isolde has none.

| Request | They ask | When it's done | If it's missed |
|---|---|---|---|
| **A cup of tea**<br>`viv_tea` | "Tea, if it is no trouble. I write badly without it." | "You remembered. I shall pretend I did not notice, and then write it down." | - |
| **A candle**<br>`adr_candle` | "A candle for the piano, if the house has one. I read better in warm light." | "There. The house sounds better already. I know. But it does." | - |
| **A cup of tea**<br>`mor_tea` | "Tea, and a window that faces the sea if you have one. Light matters." | "You're a hero. Put it on the left. The jar on the right is not milk. The jar on the right is very much not milk." | - |

Two finds from the shore, and Harold's signed book, become presents:

`viv_gift_birds_book`

> **Vivienne:** "Signed. 'For the keeper of the Hollow Hotel, who found the feather and knocked.' You should not be giving this away. I shall look after it as if it were mine, and return it if he ever asks."

`adr_gift_birds_book`

> **Adrian:** "He's written out their calls, look, as if they were notes. The gull's flat. Gulls are always flat. Thank you. This is a strange and lovely thing."

`mor_gift_birds_book`

> **Morgan:** "Oh! It's gulls. It's a great many gulls. No, I'll keep it, I just want to be honest with you. A gull had a lens cap off me once, and I haven't healed."

`iso_gift_birds_book`

> **Isolde:** "Page eleven is the roof. My roof. He has drawn the gutters correctly. Do you know how few people draw the gutters correctly?"

`mor_gift_sea_glass`

> **Morgan:** "Sea glass! Hold it up. No, up, to the window. See how it goes soft at the edges? That's the whole reason I do this, and you found it lying on a beach. Thank you."

`iso_gift_driftwood`

> **Isolde:** "Oak. Ship's timber, I think, from the grain. It has been a tree, and a hull, and then a shore. I should like to be half so good at starting again."

---

## 5. Rumours

Every finished story turns into something people say, and six of them bring a new guest.

| After | What people say | Brings |
|---|---|---|
| **Eleanor's memory** | "They say a lady at the Hollow Hotel had kept a letter forty years, and the new owner helped her send it." | Dorothea Pembrook |
| **Ambrose's story** | *stay:* "The Hollow's night porter still does his rounds, they say. Forty years after his last shift."<br>*leave:* "The Hollow's night porter has finally clocked off, they say. Forty years late, and he hung up his own keys." | Silas Wren |
| **Ivy's story** | "There's a widow got her honeymoon room back at the Hollow. Same candle, same picture, same bad carving." | - |
| **Theo's story** | "A clerk went over to the Hollow for one night and never came home. He's selling fish. They say he's never looked better." | - |
| **The piano haunting** | "There's a piano up at the Hollow that plays itself at midnight. The owner sat and heard it out, right to the end." | Agnes Thrale |
| **Harold's story** | "Birds of Hollowwick, by H. Pike. Eighty pages, mostly gulls, and the bookshop on the mainland's sold out of it twice." | Fennimore Gale |
| **The kitchen restored** | "The Hollow serves dinner again, and the fish is fresh off the boat." | Basil Crump |
| **The dumbwaiter** | *carry:* "Somebody rang for service under the Hollow, and the owner carried the tray up. At midnight. That's a proper hotel."<br>*leave:* "Something keeps ringing for service at the Hollow. They say the owner sent its tray back down, ever so politely." | - |
| **The well** | *listen:* "The owner of the Hollow leaned over the old well and listened to it. Nobody's done that since they put the lid on."<br>*cover:* "They've put the lid back on the Hollow's old well, and the cat sits on it. So that's all right." | - |
| **The landing** | "That architect who never checked out of the Hollow? She didn't run off. She went down with a lamp, and everybody else got out." | - |
| **The ending** | *keep:* "They light eleven lamps under the Hollow every night. Ask the owner why, and all you get is 'tomorrow, then'."<br>*open:* "There's a room under the Hollow where you can sit by the water and hear somebody you've missed. Bring a coat."<br>*rest:* "The Hollow's gone quiet. Not empty. Quiet, like a house where everybody's finally asleep." | - |
| **The lighthouse (6e)** | "Somebody's lit the old Hollowwick lighthouse." | Rosalind Kemp |

Nell passes them on in one of three ways:

- Here's what they're saying on the boat. "..." I told them it sounded about right.
- Ferryman had this off a woman in a hat. "..." So now it's everybody's.
- "..." That's word for word. I charged them extra for the fish.

The harbour board shows one at a time: Heard on the crossing: "..."
