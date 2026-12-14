function toggle_simple_prompt --description 'Toggle a plain unstyled prompt for clean terminal copy/paste'
    if set -q _simple_prompt
        set -e _simple_prompt
        functions -e fish_prompt fish_right_prompt
        # Re-define the saved originals (functions -e does not re-autoload)
        [ -n "$_simple_prompt_saved" ]
        and eval "$_simple_prompt_saved"
        [ -n "$_simple_prompt_saved_right" ]
        and eval "$_simple_prompt_saved_right"
        set -e _simple_prompt_saved _simple_prompt_saved_right
        echo "Fancy prompt restored."
    else
        # Save the full definitions before overriding them
        set -g _simple_prompt_saved (functions fish_prompt | string collect)
        set -g _simple_prompt_saved_right (functions fish_right_prompt 2>/dev/null | string collect)
        set -g _simple_prompt
        function fish_prompt --description 'Plain prompt for clean copy/paste'
            echo -n (hostname -s)':'(prompt_pwd)'$ '
        end
        function fish_right_prompt --description 'Empty right prompt while simple'
        end
        echo "Simple prompt enabled."
    end
end
