import sys
import unittest
from unittest.mock import patch

import copy_job

ARGS = [
    "--job-project", "job-project",
    "--dataset-project", "dataset-project",
    "--dataset", "test_dataset",
    "--source-table", "source_table",
    "--destination-table", "destination_table",
    "--location", "test-region",
]


class CopyJobTest(unittest.TestCase):
    @patch("copy_job.bigquery.Client")
    def test_explicit_and_unset_reservation(self, client):
        reservation = "projects/admin/locations/test-region/reservations/reservation"
        for args, expected in [([], None), (["--reservation", reservation], reservation)]:
            with self.subTest(reservation=expected), patch.object(
                sys, "argv", ["copy_job.py", *ARGS, *args]
            ):
                client.reset_mock()
                copy_job.main()
                client.assert_called_once_with(project="job-project")
                call = client.return_value.copy_table.call_args
                self.assertEqual(call.args, (
                    "dataset-project.test_dataset.source_table",
                    "dataset-project.test_dataset.destination_table",
                ))
                self.assertEqual(call.kwargs["location"], "test-region")
                config = call.kwargs["job_config"].to_api_repr()
                self.assertEqual(config.get("reservation"), expected)
                self.assertEqual(config["copy"]["createDisposition"], "CREATE_IF_NEEDED")
                self.assertEqual(config["copy"]["writeDisposition"], "WRITE_APPEND")
                client.return_value.copy_table.return_value.result.assert_called_once()

    @patch("copy_job.bigquery.Client")
    def test_copy_failure_is_propagated(self, client):
        client.return_value.copy_table.return_value.result.side_effect = RuntimeError("copy failed")
        with patch.object(sys, "argv", ["copy_job.py", *ARGS]):
            with self.assertRaisesRegex(RuntimeError, "copy failed"):
                copy_job.main()


if __name__ == "__main__":
    unittest.main()
