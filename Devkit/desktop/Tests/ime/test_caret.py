from contextlib import redirect_stderr, redirect_stdout
from io import StringIO
import unittest
from unittest.mock import patch

if __package__:
    from . import check
else:
    import check


class CaretTests(unittest.TestCase):
    field = 'LoomDesktop: field 1 "日" selection 1..1 marked 0..1 undo 1 caret 2 3 1 12'
    convert = "LoomDesktop: step convert"
    end = "LoomDesktop: step end"

    def measure(self, trace, step=None):
        errors = StringIO()
        with patch.object(check, "lines", return_value=trace), \
                patch.object(check, "painted", return_value=(2, 3, 3, 15)) as painted, \
                redirect_stdout(StringIO()), redirect_stderr(errors):
            failed = check.caret("trace.log", "caret.png", 1, step)
        return failed, errors.getvalue(), painted.called

    def test_unknown_step_does_not_use_the_last_field(self):
        failed, errors, measured = self.measure([self.convert, self.field], "caret")
        self.assertTrue(failed)
        self.assertFalse(measured)
        self.assertIn("trace.log", errors)
        self.assertIn("'caret'", errors)

    def test_native_rectangle_alone_cannot_locate_the_painted_field(self):
        for trace in ([self.convert], [self.convert, "LoomDesktop: native caret 2 3 3 15"]):
            with self.subTest(trace=trace):
                failed, errors, measured = self.measure(trace, "convert")
                self.assertTrue(failed)
                self.assertFalse(measured)
                self.assertIn("field", errors)
                self.assertIn("'convert'", errors)

    def test_named_step_keeps_the_latest_field_as_of_its_end(self):
        trace = [self.field, self.convert, self.end, self.field.replace("caret 2", "caret 12")]
        for step in ("start", "convert"):
            with self.subTest(step=step):
                self.assertEqual(self.measure(trace, step), (False, "", True))
        self.assertTrue(self.measure(trace, "end")[0])
        self.assertTrue(self.measure(trace)[0])
