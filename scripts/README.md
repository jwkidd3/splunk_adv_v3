# Scripts

Container helpers. Splunk runs in Docker as container `splunk` (image `splunk/splunk:10.4.3`), at http://localhost:8000, `admin` / `password`.

| Task | Mac/Linux | Windows |
|------|-----------|---------|
| Start | `bash start-splunk.sh` | `start-splunk.bat` |
| Before class: install the class app, no data (students then do Lab 1) | `bash setup-class.sh` | `setup-class.bat` |
| Instead of Lab 1: load everything | `bash load-all-data.sh` | `load-all-data.bat` |
| Stop (keeps data) | `bash stop-splunk.sh` | `stop-splunk.bat` |
| Reset (deletes everything) | `bash cleanup-splunk.sh` | `cleanup-splunk.bat` |
| Pull course updates | `bash update-course.sh` | `update-course.bat` |

Instructor data generation, app install and lab validation live in `../tools/` (see the top-level README).
