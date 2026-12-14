#!/bin/bash
set -euo pipefail
HERE="$(cd "$(dirname "$0")" && pwd)"
SOURCE="$HERE/red-riot-racing"
REPO="$(osascript -e 'POSIX path of (choose folder with prompt "Choose your red-riot-racing-site GitHub repository folder")')"
if [[ ! -d "$REPO/red-riot-racing" ]] || [[ ! -d "$REPO/.git" ]]; then
  osascript -e 'display alert "Wrong folder" message "Choose your GitHub repository ROOT (red-riot-racing-site), containing both .git and red-riot-racing."'; exit 1
fi
if [[ ! -f "$REPO/.pages.yml" ]]; then
  osascript -e 'display alert "Missing CMS config" message "Existing .pages.yml missing; nothing changed."'; exit 1
fi
cd "$REPO"
if [[ "$(git branch --show-current)" != "redesign-preview" ]]; then
  osascript -e 'display alert "Wrong branch" message "Select redesign-preview in GitHub Desktop first. Nothing changed."'; exit 1
fi
if [[ -n "$(git status --porcelain)" ]]; then
  osascript -e 'display alert "Uncommitted changes" message "Commit or stash any current changes in GitHub Desktop first. Nothing changed."'; exit 1
fi
BACKUP="$HOME/Desktop/Red-Riot-Racing-Pre-V633-$(date +%Y%m%d-%H%M%S).zip"
/usr/bin/ditto -c -k --sequesterRsrc "$REPO" "$BACKUP"
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT
mkdir -p "$TMP/preserved"
/usr/bin/ditto "$REPO/red-riot-racing/data" "$TMP/preserved/data"
if [[ -d "$REPO/red-riot-racing/media" ]]; then /usr/bin/ditto "$REPO/red-riot-racing/media" "$TMP/preserved/media"; fi
/usr/bin/ditto "$SOURCE" "$REPO/red-riot-racing"
# Overlay original existing CMS files onto fresh site, keeping newly introduced merch-products.json
/usr/bin/ditto "$TMP/preserved/data" "$REPO/red-riot-racing/data"
if [[ -d "$TMP/preserved/media" ]]; then /usr/bin/ditto "$TMP/preserved/media" "$REPO/red-riot-racing/media"; fi
# Add the position visibility file for existing repos without modifying current leadership JSON.
if [[ ! -f "$REPO/red-riot-racing/data/leadership-visibility.json" ]]; then
  /usr/bin/ditto "$SOURCE/data/leadership-visibility.json" "$REPO/red-riot-racing/data/leadership-visibility.json"
fi
# Expose individual visibility toggles in Pages CMS without replacing other CMS configuration.
if ! grep -q '^[- ]*name: leadership_visibility$' "$REPO/.pages.yml"; then
cat >> "$REPO/.pages.yml" <<'YAML'

- name: leadership_visibility
  label: Leadership — Show or hide positions
  type: file
  path: red-riot-racing/data/leadership-visibility.json
  format: json
  fields:
  - name: president
    label: Show President
    type: boolean
    default: true
  - name: vice_president
    label: Show Vice President
    type: boolean
    default: true
  - name: chassis_and_suspension_lead
    label: Show Chassis and Suspension Lead
    type: boolean
    default: true
  - name: powertrain_lead
    label: Show Powertrain Lead
    type: boolean
    default: true
  - name: electrical_lead
    label: Show Electrical Lead
    type: boolean
    default: true
  - name: manufacturing_and_fabrication_lead
    label: Show Manufacturing and Fabrication Lead
    type: boolean
    default: true
  - name: vehicle_dynamics_lead
    label: Show Vehicle Dynamics Lead
    type: boolean
    default: true
  - name: design_and_cad_lead
    label: Show Design and CAD Lead
    type: boolean
    default: true
  - name: safety_and_technical_inspection_lead
    label: Show Safety and Technical Inspection Lead
    type: boolean
    default: true
  - name: head_of_business
    label: Show Head of Business
    type: boolean
    default: true
  - name: social_media_lead
    label: Show Social Media Lead
    type: boolean
    default: true
  - name: sponsorship_lead
    label: Show Sponsorship Lead
    type: boolean
    default: true
  - name: budget_lead
    label: Show Budget Lead
    type: boolean
    default: true
YAML
fi
# Allow per-entry visibility for custom/additional leadership positions.
# Existing roster content is preserved; custom entries without this field remain displayed.
# Add the optional additional-roster entry visibility switch to an existing CMS schema.
if grep -q '^- name: leadership$' "$REPO/.pages.yml" && ! grep -q 'label: Display this additional roster entry' "$REPO/.pages.yml"; then
  awk '
    /^- name: leadership$/ { inside=1 }
    inside && /^- name: / && $0 !~ /leadership/ { inside=0 }
    inside && /^  - name: order$/ { seen_order=1 }
    { print }
    inside && seen_order && /^    type: number$/ {
      print "  - name: visible"
      print "    label: Display this additional roster entry"
      print "    type: boolean"
      print "    default: true"
      seen_order=0
    }
  ' "$REPO/.pages.yml" > "$TMP/leadership-pages.yml"
  cp "$TMP/leadership-pages.yml" "$REPO/.pages.yml"
fi
# Add new merchandise collection CMS editor without discarding the current expanded CMS edits.
if ! grep -q '^[- ]*name: merch_products$' "$REPO/.pages.yml"; then
cat >> "$REPO/.pages.yml" <<'YAML'

- name: merch_products
  label: Proposed merchandise items
  type: file
  path: red-riot-racing/data/merch-products.json
  format: json
  list: true
  fields:
  - name: name
    label: Item name
    type: string
    required: true
  - name: category
    label: Category
    type: string
  - name: status
    label: Status / coming soon label
    type: string
  - name: image
    label: Concept image (optional)
    type: image
  - name: visible
    label: Display this concept
    type: boolean
YAML
fi
# Add a separate CMS editor for the Three Rs while preserving the existing .pages.yml settings.
if ! grep -q 'name: editor_three_rs' "$REPO/.pages.yml"; then
cat >> "$REPO/.pages.yml" <<'YAML'

- name: editor_three_rs
  label: About page — Three Rs / Our identity
  type: file
  path: red-riot-racing/data/editor-three-rs.json
  format: json
  fields:
  - name: red
    label: Red — Our roots
    type: text
  - name: riot
    label: Riot — Our approach
    type: text
  - name: racing
    label: Racing — Our ambition
    type: text
  - name: by_mcpherson_college
    label: By McPherson College — Our foundation
    type: text
YAML
fi
# V6.23: retain the V6.5 behavior and add the fourth description editor without replacing user's existing .pages.yml or JSON.
# If editor_three_rs exists, insert the new field directly after the Racing field.
if grep -q 'name: editor_three_rs' "$REPO/.pages.yml" && ! grep -q 'name: by_mcpherson_college' "$REPO/.pages.yml"; then
  awk '
  /^- name: editor_three_rs$/ { in_block=1 }
  in_block && /^- name: / && $0 !~ /editor_three_rs/ { in_block=0 }
  in_block && /^  - name: racing$/ { after_racing=1 }
  { print }
  in_block && after_racing && /^    type: text$/ {
    print "  - name: by_mcpherson_college"
    print "    label: By McPherson College — Our foundation"
    print "    type: text"
    after_racing=0
  }
  ' "$REPO/.pages.yml" > "$TMP/pages-updated.yml"
  cp "$TMP/pages-updated.yml" "$REPO/.pages.yml"
fi
osascript -e 'display dialog "V6.33 preview installed on redesign-preview. Current content, sponsors, leadership, updates and media were preserved. Your emergency backup is on the Desktop. Review in GitHub Desktop before committing." buttons {"OK"} default button "OK"'
