# abstraction-provenance: {"artifact_sha256": "484724adb2cd8d2da0fee61a3749cc45cdb4ab5c6b372a80cbc330cf50e10982", "source_sha256": "4f983e18647beafe2b9b2b47b22a387ea65bb995eabb76e5206fc5b0ebb175d2", "target_language": "tcl"}
# firstscript.html — portiert nach tcl
# Quelle: html, OpenClaw@gateway1:skills/scripting-utils/references/eggdrop/firstscript.html
# auch in: OpenClaw@gateway2:skills/scripting-utils/references/eggdrop/firstscript.html
# Erzeugt: 2026-12-10 durch ABSTRACTIONS_MANAGER.py

P3: "First, read through the script. Very few commands are listed here intentionally, but as you want to develop more advanced scripts, you will definitely want to get familiar with the <a ...>core Tcl language commands</a>, especially the string- and list-related commands, as well as Eggdrop’s own library of custom Tcl commands, located in <a ...>tcl-commands.doc</a>"

P4: "If you have the .tcl command enabled, you can load a script by typing ‘.tcl source script/file.tcl’ to load it. Otherwise, add it to your config file like normal (examples to do so are at the bottom of the config file) and ‘.rehash’ or ‘.restart’ your bot."

P5: "Let’s look at a very basic example script that greets users as they join a channel:"

[pre block 1]

P6: "Whew! There’s a lot going on here. You’ll generally see scripts broken into a few key parts- the header, the config section, and the code section. Ok, let’s go over this piece by piece. First, the header of the script:"

[pre block 2]

P7: "Any line prefixed by a # means it is comment, and thus ignored. You can type whatever you want, and it won’t matter. When writing scripts (especially if you want to give them to other people, it is good to use comments in the code to show what you’re doing. Here though, we use it to describe what the script is and, most importantly, who wrote it! Let’s give credit where credit is due, right? You may want to give users a way to contact you as well."

P8: "Next, let’s look at the configuration section:"

[pre block 3]

P9: "To make scripts easy to use, you’ll want to have a section that allows users to easily change the way the script operates, without having to edit the script itself. Here, we have two settings: one that controls which method the Eggdrop uses to greet a user, and a second with the message to greet the user with. Sure, we could hard-code that into the code section below, but in larger scripts that makes things harder to find, and also forces you to potentially have to make the same change multiple times in code. Why not make it simple and do it once, up top? Notice the settings do not have #s in front of them- they are variables that will be used by the script later on. And of course, the standard ominous warning not to change anything below!"

P10: "Now, let’s look start to dissect the actual code!:"

[pre block 4: bind]

P11: "This is a bind. This sets up an action that Eggdrop will react to. You can read <a class="reference external" href="https://docs.eggheads.org/using/tcl-commands.html">all the binds that Eggdrop uses here.</a> Generally, we like to place all binds towards the top of the script so that they are together and easy to find. Now, let’s look at documentation of the bind join together."

Table (as above).

P12: "So here, we can start to match the bind listed in the code to how it is described in the documentation. The first term after the bind command is ‘join’, showing that it is a join bind, which means the action we define here will take place each time a user joins a channel. The next term is ‘mask’, and it says it is in the form “#channel <a ...>nick!user@host</a>”. This is where we can start to refine exactly when this bind is triggered. If we want it to work for every person joining every channel Eggdrop is on, then a simple ‘*’ will suffice here- that will match everything. If we wanted this bind to only work in #foo, then the mask would be “#foo *”. If we wanted to greet users on every channel, but only those who are on AOL, the mask would be “* <a ...>*!*@*.aol.com</a>”. Finally the ‘proc’ argument is the name of the Tcl proc we want to call, where the code that actually <em>does stuff</em> is located."

P13: "So to sum up this line from the example script: When a user joins on any channel and with any hostmask, run the code located in proc ‘greet’."

P14: "Now that we told the Eggdrop what action to look for, we need to tell it what to do when that action occurs!:"

[pre block 5: proc greet...]

P15: "This is how we declare
