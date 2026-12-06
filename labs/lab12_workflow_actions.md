# Lab 12 — Creating and Using Workflow Actions

**Module 12 · Creating and Using Workflow Actions**

**App: `splunk_adv`.** Run every search and create every object in this app.

**Scenario:** analysts are tracking repeated login attempts from outside
addresses and need to act on an address without leaving the event.

## Before you start

One of the two actions targets a web service. So the lab works with no
internet access, this repository ships a local one. Start it now and leave it
running:

```bash
python3 tools/ip_lookup_server.py
```

It serves on `http://127.0.0.1:8888` and needs nothing beyond the Python
standard library.

> Link actions open in *your own browser*, not inside Splunk. `127.0.0.1`
> therefore means your machine, even when Splunk runs in a container.

## Task 1 — A GET action

1. Go to **Settings → Fields → Workflow actions** and click
   **New Workflow Action**.

2. Configure it:

   | Field | Value |
   | ----- | ----- |
   | Destination app | `splunk_adv` |
   | Name | `lookup_src_ip` |
   | Label | `Look up IP: $src_ip$` |
   | Apply only to the following fields | `src_ip` |
   | Show action in | Both |
   | Action type | link |
   | URI | `http://127.0.0.1:8888/whois?ip=$src_ip$` |
   | Open link in | New window |
   | Link method | get |

3. Save.

4. Return to the class app and search over **Last 24 hours**:

   ```
   index=security sourcetype=linux_secure src_ip=*
   ```

   Refresh the browser if the action does not appear.

5. Expand an event with an `src_ip`, click **Event Actions**, and choose
   **Look up IP: {address}**. A window opens with a registration record.

6. Notice the Label in the menu shows the actual address, not `$src_ip$`. What
   does that tell you about when substitution happens? ______________________

## Task 2 — A search action

7. Create a second workflow action:

    | Field | Value |
    | ----- | ----- |
    | Destination app | `splunk_adv` |
    | Name | `search_failures_by_ip` |
    | Label | `Failed logins from $src_ip$` |
    | Apply only to the following fields | `src_ip` |
    | Action type | **search** |
    | Search string | `index=security sourcetype=linux_secure "Failed password" src_ip=$src_ip$` |
    | Run in app | `splunk_adv` |
    | Run search in | New window |
    | Use the same time range | ticked |

8. Save, re-run the step 4 search, and fire it from an event.

9. Stop the local server with Ctrl-C and try both actions again. Which
    still works, and why? ______________________

## Task 3 — Scoping

10. Edit `lookup_src_ip` and clear **Apply only to the following fields**.
    Save, and run a search against the web index instead:

    ```
    index=web sourcetype=access_combined
    ```

11. Open an event's Event Actions menu. What has gone wrong?
    ______________________

12. Put the field scope back.

## Answers

<details>
<summary>Expand after attempting.</summary>

**Step 6** — Substitution happens when the menu is built, per event, not when
the action is saved. That is why the same object produces a different label on
every event.

**Step 9** — Only the search action. It runs SPL in the same Splunk instance
and never leaves the machine, so it has no external dependency at all.

**Step 11** — The action now appears on every event in every search, including
events with no `src_ip` at all, where it produces a broken lookup. Scoping is
not cosmetic — an action offered everywhere is one people learn to ignore.

</details>
