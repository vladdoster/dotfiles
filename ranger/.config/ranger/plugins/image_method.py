"""Pick the image preview protocol from $TERM at startup.

SSH forwards $TERM but not $TERM_PROGRAM, so $TERM is the only hint that
reaches a remote ranger. kitty sets it to xterm-kitty. WezTerm and iTerm2
leave xterm-256color and render the iTerm2 protocol. Both protocols send the
image bytes inline, so previews work over SSH.

Override with RANGER_IMAGE_METHOD (e.g. kitty, iterm2, ueberzug).
"""

import os

import ranger.api

_previous_hook_init = ranger.api.hook_init


def hook_init(fm):
    method = os.environ.get('RANGER_IMAGE_METHOD')
    if not method:
        method = 'kitty' if 'kitty' in os.environ.get('TERM', '') else 'iterm2'
    fm.settings.preview_images_method = method
    return _previous_hook_init(fm)


ranger.api.hook_init = hook_init
