function f --description 'Find CVEs'
    for FILE in $argv
        cd $UCT && find -L . -name "$FILE"
    end
end

function fv --description 'Edit CVEs'
    set FILES (f $argv)
    cd $UCT && vim -p $FILES
    $UCT/scripts/check-syntax $FILES
end

function qd --wraps='quilt diff' --description 'alias qd quilt diff'
    quilt diff $argv
end

function qi --wraps='quilt import' --description 'alias qi quilt import'
    quilt import $argv
end

function qr --wraps='quilt refresh' --description 'alias qr quilt refresh'
    quilt refresh $argv
end

function qrt --wraps='cd ~/git-pulls/qa-regression-testing' --description 'alias qrt cd ~/git-pulls/qa-regression-testing'
    cd ~/git-pulls/qa-regression-testing $argv
end

function qs --wraps='quilt series' --description 'alias qs quilt series'
    quilt series $argv
end

function ubf --wraps='umt build --force' --description 'alias ubf umt build --force'
    umt build --force $argv
end

function ubof --wraps='umt build-orig --force' --description 'alias ubof umt build-orig --force'
    umt build-orig --force $argv
end

function uct --wraps='cd ~/git-pulls/ubuntu-cve-tracker' --description 'alias uct cd ~/git-pulls/ubuntu-cve-tracker'
    cd ~/git-pulls/ubuntu-cve-tracker $argv
end

function ust --wraps='cd ~/git-pulls/ubuntu-security-tools' --description 'alias ust cd ~/git-pulls/ubuntu-security-tools'
    cd ~/git-pulls/ubuntu-security-tools $argv
end

function uqt --wraps='cd ~/git-pulls/ubuntu-qa-tools' --description 'alias uqt cd ~/git-pulls/ubuntu-qa-tools'
    cd ~/git-pulls/ubuntu-qa-tools $argv
end

function vc --wraps='vim debian/changelog' --description 'alias vc vim debian/changelog'
    vim debian/changelog $argv
end

function vd --wraps='vim ../source/*.debdiff' --description 'alias vd vim ../source/*.debdiff'
    vim ../source/*.debdiff $argv
end

function wi --wraps='workshop init dotfiles --sdks opencode --base ubuntu@26.04' --wraps='workshop init default --sdks opencode --base ubuntu@26.04' --description 'alias wi workshop init default --sdks opencode --base ubuntu@26.04'
    workshop init default --sdks opencode --base ubuntu@26.04 $argv
end

function yabs --wraps='cd ~/git-pulls/yabs' --description 'alias yabs cd ~/git-pulls/yabs'
    cd ~/git-pulls/yabs $argv
end

set -l releases
if set -q UCT; and test -f "$UCT/scripts/cve_lib.py"
    set releases (PYTHONPATH=$UCT/scripts python3 -c 'import cve_lib; print("\n".join(dict.fromkeys(list(cve_lib.active_esm_releases) + [cve_lib.release_progenitor(r) for r in cve_lib.active_esm_releases] + [cve_lib.devel_release])))')
end

for release in $releases
    set -l func_name (string replace -a '/' '_' $release)
    function $func_name --inherit-variable release --description "Jump to $release build directory"
        set -l dir_name (string replace -a '/' '_' $release)
        set -l dir $PWD
        while test "$dir" != "/"
            if test -e "$dir/$dir_name"
                set -l matches $dir/$dir_name/(basename $dir)-*
                if test (count $matches) -gt 0
                    cd $matches
                    return 0
                end
            end
            set dir (dirname $dir)
        end
        echo "No build directory found for $release" >&2
        return 1
    end
end

