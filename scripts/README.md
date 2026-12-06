# Scripts

Container helpers. Splunk runs in Docker as container `splunk` (image `splunk/splunk:10.4.3`), at http://localhost:8000, `admin` / `password`.

| Task | Mac/Linux | Windows |
|------|-----------|---------|
| Start | `bash start-splunk.sh` | `start-splunk.bat` |
| Load all course data (does Lab 1 for you) | `bash load-data.sh` | `load-data.bat` |
| Stop (keeps data) | `bash stop-splunk.sh` | `stop-splunk.bat` |
| Reset (deletes everything) | `bash cleanup-splunk.sh` | `cleanup-splunk.bat` |
| Pull course updates | `bash update-course.sh` | `update-course.bat` |

Instructor data generation, app install and lab validation live in `../tools/` (see the top-level README).
