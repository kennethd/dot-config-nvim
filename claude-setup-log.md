# neovim with local models config

    ❯ what are the steps to integrate neovim with locally running LLM models?

You need two pieces: a local model server that exposes an HTTP API, and a
Neovim plugin that talks to it.

1. Run a local model server

The easiest option is Ollama:
```sh
winget install Ollama.Ollama
ollama pull qwen2.5-coder:7b      # good for code; pick a size your RAM/VRAM can hold
ollama serve                      # often already running as a background service
```
Check that it's up:
```sh
curl http://localhost:11434/api/tags
```
Other options:
 - LM Studio: a desktop app that serves an OpenAI-compatible API on http://localhost:1234/v1.
 - llama.cpp llama-server: the lightest option, also OpenAI-compatible, on http://localhost:8080/v1.

Every plugin below can talk to Ollama directly, or to any OpenAI-compatible
endpoint, so the server you pick doesn't lock you in.

Choosing a model: 7B models run well on 8 GB of VRAM. 14B to 32B models give
better answers but need more hardware. For tab-completion, use a small coder
model that supports fill-in-the-middle (FIM), such as qwen2.5-coder:1.5b or 3b,
because responses must be fast.

2. Pick a plugin for what you want


| Goal                                         | Plugin                                                                        |
| -------------------------------------------- | ----------------------------------------------------------------------------- |
| Chat buffer, inline edits, agent-style tools | codecompanion.nvim (the most popular option, with first-class Ollama support) |
| Cursor-like sidebar with diffs you apply     | avante.nvim                                                                   |
| Simple chat and rewrite commands             | gp.nvim or ollama.nvim                                                        |
| Ghost-text / completion-menu suggestions     | minuet-ai.nvim (works with nvim-cmp and blink.cmp) or llm.nvim (Hugging Face) |


3. Configure it (lazy.nvim examples)

On Windows, your config lives in `%LOCALAPPDATA%\nvim\`.

Chat and inline editing with CodeCompanion:

```js
{
  "olimorris/codecompanion.nvim",
  dependencies = { "nvim-lua/plenary.nvim", "nvim-treesitter/nvim-treesitter" },
  opts = {
    strategies = {
      chat   = { adapter = "ollama" },
      inline = { adapter = "ollama" },
    },
    adapters = {
      http = {
        ollama = function()
          return require("codecompanion.adapters").extend("ollama", {
            schema = { model = { default = "qwen2.5-coder:7b" } },
          })
        end,
      },
    },
  },
}
```

Use :CodeCompanionChat to open a chat, or select some code and run :CodeCompanion <prompt> to edit it inline.

Code completion with Minuet:

```js
{
  "milanglacier/minuet-ai.nvim",
  opts = {
    provider = "openai_fim_compatible",
    n_completions = 1,
    context_window = 1024,
    provider_options = {
      openai_fim_compatible = {
        api_key = "TERM",   -- any env var that exists; Ollama ignores the key
        name = "Ollama",
        end_point = "http://localhost:11434/v1/completions",
        model = "qwen2.5-coder:1.5b",
        optional = { max_tokens = 64, top_p = 0.9 },
      },
    },
  },
}
```

After that, add Minuet as a source in nvim-cmp or blink.cmp, or turn on its
virtual-text mode. Each mode's setup is in the plugin's README.

4. Keymaps and tuning

 - Map your common actions, for example <leader>ac to open chat and <leader>ae to edit the selection inline.
 - Lower context_window and max_tokens if completions feel slow.
 - To keep the model loaded in memory between requests, set OLLAMA_KEEP_ALIVE=30m as an environment variable.
 - Run :checkhealth codecompanion (or the health check for whichever plugin you use) if something isn't connecting.

Caveat: these plugins change their config format often. CodeCompanion in
particular has renamed config keys between major versions. If an option doesn't
work, check the plugin's current README.

If you tell me which plugin manager you use and whether you want chat,
completion or both, I can write the exact config into your Neovim setup.


## two models?

    ❯ If I want to "use a small coder model that supports fill-in-the-middle
    (FIM)", am I to install both qwen2.5-coder:1.5b for that purpose and
    qwen2.5-coder:7b for other tasks like code generation from prompts, is that right?

Yes. Pull two models and give each one a job:
```sh
ollama pull qwen2.5-coder:1.5b   # completion as you type (FIM)
ollama pull qwen2.5-coder:7b     # chat and generating code from prompts
```
Then point each plugin at its own model: Minuet at 1.5b and CodeCompanion at
7b, as in the earlier configs. Ollama loads a model when a request comes in and
unloads it after an idle period, so you never manage the two by hand.

You use two models because the jobs need different things:
 - Completion fires on almost every pause in typing. It has to answer in well
   under a second, and its suggestions are short, so a small model is enough.
 - Chat and generation run less often, and you'll wait a few seconds for them.
   Answer quality matters more there, so the bigger model is worth it.

Your hardware: I checked your machine. It has Intel Iris Xe integrated graphics
and 16 GB of RAM, with no NVIDIA or AMD GPU. That means Ollama runs the models
on your CPU. Practically:

 - Memory isn't a problem. The 1.5b model takes about 1 GB and the 7b about 5
   GB, so both can stay loaded at once.
 - Speed is the limit. 7b will probably produce only a few words per second on
   your CPU. That's fine for chat, but noticeably slow for long answers. If it
   feels too slow, try qwen2.5-coder:3b for chat.
 - Completion may feel laggy even with 1.5b. If it does, drop to
   qwen2.5-coder:0.5b, or set Minuet's context_window to around 512 and
   max_tokens to around 32. You can also make Minuet suggest only when you press
   a key instead of automatically.
 - Base models may complete better. Completion works best with a "base" model,
   which is trained to continue text, rather than the chat-tuned version you get
   by default. Ollama publishes these under tags like qwen2.5-coder:1.5b-base,
   and they're worth trying if suggestions come back chatty or oddly formatted.

To see which models are loaded and whether they're running on CPU or GPU, run ollama ps.

## lazy vim

    ❯ so far I have only installed vanilla neovim v0.12.4, I suppose lazy.nvim is
    as good a starting place as any. I am a vim user of 25 years & originally
    thought to add one piece at a time manually so I understand everything, but
    with so many options around fonts & features I know nothing about, it is
    probably easier to start with lazyvim & remove stuff that annoys me, so with
    that context in mind I am going to ask some basic setup questions


Starting from LazyVim makes sense given where you are. Some background:

 - lazy.nvim is only a plugin manager.
 - LazyVim is a full pre-configured setup built on top of lazy.nvim.
 - Neovim 0.12 also has a built-in plugin manager, vim.pack. It's worth knowing
   about if you later strip things back to a hand-built config.

LazyVim is easy to take apart later. Every feature is a plugin spec, which you
can override or turn off with enabled = false. Optional features ("extras") are
switched on from the :LazyExtras menu.

Prerequisites still missing on your machine:

|          Tool           |        Status         |                              Why                              |
|-------------------------|-----------------------|---------------------------------------------------------------|
| git, curl               | ✅ installed          |                                                               |
| ripgrep (rg)            | ❌ missing            | live grep in the file picker                                  |
| fd                      | ❌ missing            | fast file finding                                             |
| C compiler (gcc or zig) | ❌ missing            | compiling Treesitter parsers, which drive syntax highlighting |
| tree-sitter CLI         | ❌ missing            | needed by newer versions of nvim-treesitter                   |
| Nerd Font               | not checked           | the icons; without one you see boxes                          |
| lazygit                 | ❌ missing (optional) | <leader>gg git interface                                      |
| Node                    | ❌ missing (optional) | some language servers and Mason packages                      |

To install all of these with winget:
```sh
winget install BurntSushi.ripgrep.MSVC sharkdp.fd zig.zig tree-sitter.tree-sitter-cli JesseDuffield.lazygit OpenJS.NodeJS.LTS
```

Fonts: a Nerd Font is a regular programming font with icons added. Download one
from nerdfonts.com, for example JetBrainsMono Nerd Font, install it, and select
it in Windows Terminal under Settings → your profile → Appearance → Font face.
If you'd rather not have icons at all, LazyVim can run without them.

## install gcc

    ❯ it looks like all dependencies are installed except gcc, what's the best way to do that on windows?

You already have zig installed, and zig includes a full C compiler (zig cc).
Before installing gcc, I'll check whether the tree-sitter CLI can compile
parsers with zig.

  Ran 1 shell command · 1 failed

Zig won't work for this, so you do need a separate compiler. I ran a test build of a tiny parser:

 - With no compiler configured, tree-sitter build looks for Microsoft's
   compiler, cl.exe. On Windows that's the tree-sitter CLI's default, and
   nvim-treesitter uses the CLI to compile every parser.
 - With CC="zig cc", the build fails with unable to parse target query
   'x86_64-pc-windows-msvc'. The CLI passes a target name in a format zig
   doesn't accept, so zig can't stand in without a wrapper script. You can
   uninstall zig if nothing else needs it.

My recommendation is Microsoft's C++ Build Tools, because that's the compiler
the CLI looks for by default. Nothing needs configuring and no CC variable is
required. The CLI finds cl.exe itself, so you don't have to use a Developer
Command Prompt.

```sh
winget install Microsoft.VisualStudio.2022.BuildTools --override "--wait --passive --add Microsoft.VisualStudio.Workload.VCTools --includeRecommended"
```
This installs only the C/C++ command-line tools, not the Visual Studio editor.
It's large, about 2 to 5 GB. If winget can't find that ID, a newer version may
have replaced it, so run winget search BuildTools and use the current one.

A smaller option is gcc from WinLibs, about 250 MB:
```sh
winget install BrechtSanders.WinLibs.POSIX.UCRT
[Environment]::SetEnvironmentVariable('CC', 'gcc', 'User')
```
You'd need the CC=gcc setting because the CLI looks for cl.exe unless told
otherwise. I haven't tested gcc with the CLI's build on this machine. It will
probably work, but it's the less common setup, so you're more likely to hit
problems that are hard to search for.

After installing either one, restart Windows Terminal and then run
:checkhealth nvim-treesitter in Neovim. I can install whichever you choose and
re-run the test build to confirm it works.

[...install gcc...]

gcc is installed and works with tree-sitter, but I wasn't allowed to set the
CC environment variable permanently. The permission check blocked changing a
system-wide setting, so you'll need to make that change yourself.

What's done and checked:
 - gcc 16.2.0 (WinLibs) is installed at
   C:\Users\kdomb\AppData\Local\Microsoft\WinGet\Packages\BrechtSanders.WinLibs.POSIX.UCRT_Microsoft.Winget.Source_8wekyb3d8bbwe\mingw64\bin\gcc.exe,
   and winget added that folder to your PATH.
 - The tree-sitter build works with CC=gcc. It compiled the small test parser
   that failed earlier with zig.
 - Neovim can use the result. It loaded the compiled parser and parsed text with it.

What's left: tell tree-sitter to use gcc. Without that, it keeps looking for cl.exe. Pick one:

1. Set it for your whole user account. In PowerShell, run:
```sh
[Environment]::SetEnvironmentVariable('CC', 'gcc', 'User')
```
Then restart Windows Terminal fully.

2. Set it only inside Neovim. Add this line to ~/.config/nvim/lua/config/options.lua:
```config
vim.env.CC = "gcc"
```
It then applies only to Neovim, it's stored with the rest of your config in
git, and you don't need to restart the terminal.

I'd go with option 2. Once CC is set, open Neovim and run :checkhealth
nvim-treesitter, then :TSUpdate, to compile the parsers LazyVim uses.


## install nerdfont

[https://www.nerdfonts.com/font-downloads](https://www.nerdfonts.com/font-downloads)

Goin' with [Agave](https://github.com/ryanoasis/nerd-fonts/releases/download/v3.5.1/Agave.zip)

On Windows: Download .zip, extract file, select all *.ttf, right-click, Install for all users

included README.md has advice:
## Which font?

### TL;DR

* Pick your font family:
  * If you are limited to monospaced fonts (because of your terminal, etc) then pick a font with `Nerd Font Mono` (or `NFM`).
  * If you want to have bigger icons (usually around 1.5 normal letters wide) pick a font without `Mono` i.e. `Nerd Font` (or `NF`). Most terminals support this, but ymmv.
  * If you work in a proportional context (GUI elements or edit a presentation etc) pick a font with `Nerd Font Propo` (or `NFP`).


## full circle

    ❯ I think I have come full circle back to my initial question about
    integrating the now-installed ollama server & two models with the seemingly
    configured neovim; I am unsure how to choose a plugin -- I don't know what
    some of the words in the "Goal" column mean ("Ghost-text", "agent-style
    tools", "Cursor-like sidebar", etc) -- it's probably best if I describe my
    preferences.  I have always been perfectly happy with vim's auto-complete, for
    large projects I have sometimes used ctags.  That's it.  I loathe editors that
    try to insert things under or around my cursor.  Fast typing is not my goal.
    I have a little experience with creating prompts to "vibe code" small features
    or bits of UI, but afterward I take ownership of it and review it thoroughly
    and own it.  I expect as I get used to the tools, my usage will evolve, but
    this is where I am at now

Based on that, I'd install one plugin, CodeCompanion, and use only its chat
buffer. I'd skip AI completion entirely.

What those terms mean:
 - Ghost text: faded suggested code that appears after your cursor as you
   type, accepted with Tab. This is exactly the "inserting things around my
   cursor" you dislike, so skip it.
 - AI completion: the same idea, but the suggestions appear as entries in the
   normal completion menu. Also skip it, along with the 1.5b model. You can
   remove the model with ollama rm qwen2.5-coder:1.5b.
 - Chat buffer: a split containing an ordinary editable buffer. You type a
   prompt and the model's reply streams in as markdown. You yank what you want
   from it and paste it yourself. Nothing touches your code unless you put it
   there.
 - Inline edit: you select a range, describe a change, and the plugin shows it
   as a diff for you to accept or reject. It happens only when you ask for it.
   You may want this later.
 - Agent-style tools: the model can read files, run commands and edit code by
   itself across several steps. That's the "vibe code a feature" workflow. It
   works poorly with 7B models on a CPU, so ignore it for now.
 - Cursor-like sidebar: Cursor is an AI-focused fork of VS Code. Plugins like
   avante.nvim copy its panel, where AI-proposed edits flow into your files.
   That's more automation than you want right now.


Why CodeCompanion fits:
- Its chat is a real Neovim buffer, so all your usual motions, registers and :w work in it.
- You can send it context explicitly: a visual selection, a buffer or a file.
- Nothing happens unless you run a command or press a key.
- Its inline-edit and agent features are there when you want them, so you won't need to switch plugins later.

Something in LazyVim you may find annoying: LazyVim includes blink.cmp, which
opens a completion menu as you type. It isn't AI, but it is the
pop-up-under-the-cursor behaviour you dislike. It can be changed to open only
when you press <C-Space>, the closest equivalent to Vim's <C-n>/<C-x>
completion, or removed in favour of Vim's built-in completion.

I can write lua/plugins/codecompanion.lua for your config, wired to
qwen2.5-coder:7b with chat only and a couple of <leader> keymaps. I'll check
it against the plugin's current README, since its config format changes
between versions, and load it headless to confirm it works. I can also set
blink.cmp to open only on <C-Space> if you'd like.


    ❯ I do like vim's tab completion; it does appear as a popup below the cursor
    when i hit <tab> in the middle of a word & allows me to scroll through
    matches; it is informed by symbols in the project, the language, or for
    complicated projects whatever the ctags file is built with.

Vim doesn't bind <Tab> to completion by default. In plain Vim, Tab in insert
mode inserts a tab. Your Tab completion comes from a plugin such as SuperTab
or a mapping in your vimrc, which calls that same built-in completion when the
cursor is after a word. I couldn't open ~/vimfiles/vimrc to confirm, because
it's outside the folders I'm allowed to read here. Either way, the menu you're
used to is Vim's built-in one, and the plugin or mapping decides when it appears.

So you're fine with completion as long as it shows only when you press a key.
Here are two ways to get that in your new setup.

Option 1: keep LazyVim's blink.cmp and change when it appears.
 - Turn off the automatic menu so it opens only when you press <Tab> after a
   word. At the start of a line or after a space, Tab inserts a tab as usual.
 - Its sources are the language server (LSP), the words in your buffers, file paths and snippets.
 - LSP gives roughly what ctags did, but better informed, because it
   understands the language. It powers go-to-definition, references and so on.

Option 2: remove blink.cmp and use Neovim's built-in completion, which is
Vim's completion with additions.
 - Neovim automatically points omni completion (<C-x><C-o>) and tag jumps
   (<C-]>) at the LSP when a language server attaches. Your existing Vim habits
   then reach the LSP without any extra setup.
 - 'complete' still includes your tags file for <C-n>, so ctags keeps working.
 - You'd add the same kind of Tab mapping you have now. If you're using
   SuperTab, it works in Neovim too.

I'd go with option 2. It's the Vim completion you've used for 25 years, with
LSP behind the commands you already know, and no extra plugin with its own
settings to learn. Option 1 is the way to go if you want a nicer menu, such as
documentation shown beside the entries.

Either way the AI chat is separate. When you're ready, I can write the
completion change and the CodeCompanion chat config together. If you'd like me
to match your current Tab behaviour exactly, paste the Tab mapping or plugin
line from your vimrc, or let me read ~/vimfiles/vimrc.

## update configs

I've made both changes in ~/.config/nvim: completion now opens only when you
press Tab, and CodeCompanion is set up as a chat-only assistant using
qwen2.5-coder:7b.

1. Completion
 - lua/plugins/completion.lua turns off blink.cmp, so no menu pops up while you type.
 - lua/config/completion.lua sets up Neovim's built-in completion, and options.lua now loads it. It works like this:
 - <Tab> after a word opens the menu and inserts the first match, as <C-n> does in Vim.
 - <Tab> / <S-Tab> with the menu open move forward and back through the matches.
 - <Tab> after a space or at the start of a line inserts a literal tab.
 - Where matches come from: the language server, if one is running for that
   file, otherwise words from your buffers and your tags file.
 - <C-n>/<C-p>, <C-x><C-o> (language server) and <C-x><C-]> (tags) all work as usual.

2. AI chat
 - lua/plugins/codecompanion.lua points every CodeCompanion feature at Ollama. The plugin's default is GitHub Copilot.
 - <leader>ac shows or hides the chat split, <leader>an opens a new chat, and
   <leader>aa in visual mode adds the selection to the chat.
 - In the chat: <CR> or <C-s> sends, q stops a response, ga switches model, gx clears and <C-c> closes.
 - Answers appear only in the chat buffer, so nothing is written into your code.

The current plugin uses interactions = {...} where older guides use
strategies, so my example from the start of this conversation wouldn't have
worked. This config follows the docs bundled with the version just installed.


What I checked:
 - The full config loads headlessly with no errors.
 - blink.cmp is gone and the Tab mapping is in place.
 - CodeCompanion resolves to ollama / qwen2.5-coder:7b, and Ollama is serving that model.
 - In a test buffer, Tab after ele gave elephant, a second Tab gave elegant,
   and Shift-Tab went back. After a space or at the start of a line, Tab
   inserted a tab.

Not checked:
 - Completion from a language server: none is attached in a test buffer, so I couldn't try it.
 - A real chat exchange: the model runs on your CPU, so expect the first reply to take a while.

Two things to do in a fresh terminal:
 1. Compile the syntax parsers. My headless runs started LazyVim's automatic
    parser build, and the first run quit partway through. It left 24 stale lock
    files, which I deleted. No parsers were built, so open Neovim and run
    :TSUpdate, then :checkhealth nvim-treesitter.
 2. Commit the changes. They aren't committed yet: the three new files, the
    options.lua change, and LazyVim's own lazy-lock.json and lazyvim.json.

You can also remove the unused completion model with ollama rm qwen2.5-coder:1.5b.


## nerdfonts revisited


    ❯ I'm still a little confused about nerdfonts; your instructions seem to
    say I have to use it as my system-wide font, can't I just tell neovim to
    use the nerdfont and leave the rest of my system alone?

No, nothing changes system-wide. There are two separate steps, and neither affects other programs:

 1. Installing the font only makes it available, like adding a package. Your
    desktop, browser and other apps keep the fonts they use now.
 2. Selecting it is done in one place: the program that draws Neovim's text.

Your options, from least to most change:

 - A dedicated Windows Terminal profile. In Settings, duplicate your profile,
   name it "Neovim", set its font to the Nerd Font, and set its command line to
   nvim. Your other profiles keep their current font, and Neovim opens in its
   own tab type from the dropdown.
 - The same font with icons added. Windows Terminal's default font is Cascadia
   Mono. Microsoft publishes Nerd Font versions of it, named "Cascadia Mono NF"
   and "Cascadia Code NF", in the releases of the Cascadia Code GitHub project.
   If you switch your normal profile to that, everything looks exactly as it
   does now, and the icons start working in Neovim.
 - A graphical Neovim app. Apps like Neovide have their own window, so you set
   the font in your Neovim config with vim.o.guifont = "JetBrainsMono Nerd
   Font:h11", and the terminal isn't involved at all.
 - No Nerd Font. You can tell LazyVim not to use icons, and nothing needs installing.

Recent versions of Windows Terminal may also accept a comma-separated list of
fonts, such as your normal font followed by the icons-only "Symbols Nerd
Font", which fills in only the characters your normal font lacks. I'm not sure
which version added that, so check it on your machine before relying on it.

I'd pick the Cascadia Mono NF option if you like your terminal as it is.
Otherwise, the dedicated profile keeps Neovim completely separate.


    ❯ not system wide, but I spend most of my time in the terminal, often over
    ssh, which i don't want to change, so i will use your first option, or
    perhaps try each of the first two

Either option works. Since you spend so much time in SSH, it helps to know
that the font always comes from your local terminal. Neovim running on a
remote machine will show icons too, as long as the remote config uses them.
Neither option changes what your SSH sessions send or receive.

Option 1: a dedicated Neovim profile
 1. Download a Nerd Font, unzip it, select the .ttf files, then right-click
    and choose Install. This installs it for your user only and doesn't need
    admin rights.
 2. In Windows Terminal, open Settings, select your usual profile in the sidebar, and choose Duplicate.
 3. In the copy, set Name to Neovim and Command line to nvim. If you want it
    to open in a particular folder, set Starting directory.
 4. Under Appearance, set Font face to the Nerd Font, for example JetBrainsMono Nerd Font Mono.
 5. Open it from the dropdown next to the new-tab button.

Option 2: Cascadia Mono NF
 1. From the latest release at github.com/microsoft/cascadia-code/releases,
    install the files whose names contain NF, for example CascadiaMonoNF.ttf.
 2. Change Font face to Cascadia Mono NF in your normal profile, or just in the duplicated one.

Letters look identical to what you have now. The NF version only adds the icon
characters, so your SSH and shell sessions look the same.

Font names: Nerd Fonts usually come in a few variants. Pick the one ending in
"Mono", for example JetBrainsMono Nerd Font Mono. In that version every icon
is exactly one character wide, so icons can't overlap the text next to them.
That matters if you also use the font for ordinary terminal work.

Once it's set up, open Neovim and run :checkhealth snacks or :Lazy. If icons
show up instead of boxes or question marks, the font is working.


    ❯ i ocnsider neovim a full-blown bloated ide, i will stick to console vim over ssh

That makes sense for how you work, and nothing we set up changes it. The
Neovim config, the font and the completion setup all live on this Windows
machine. Your SSH sessions and remote Vim are untouched, and Vim needs no Nerd
Font unless you add icon plugins.

The bloat comes mostly from LazyVim, which pulls in dozens of plugins. Neovim
on its own is close to Vim. That's useful to know if you ever want the
local-LLM chat without an IDE around it.

If you do want an AI chat in console Vim over SSH later, two things are involved:
 - A Vim plugin. vim-ai, for example, gives a chat buffer in plain Vim. Its chat is a normal buffer and it never edits code unless you run a command. It can point at Ollama's OpenAI-compatible endpoint, http://localhost:11434/v1.
 - Reaching Ollama from the remote machine. Ollama runs on your Windows machine, so forward the port back through SSH:
```sh
ssh -R 11434:localhost:11434 yourhost
```
Remote Vim can then reach your local model at localhost:11434, and Ollama stays private to your Windows machine.

Before relying on vim-ai, check its README for the current Ollama config,
since that may have changed. I can help set it up if you get there.



<!-- vim: set ff=unix nofoldenable : -->
