"""Small regression checks for the serial comma scanner."""
import runpy
import unittest

candidates = runpy.run_path(__file__.replace('oxford-test.py', 'oxford-check.py'))['candidates']


class OxfordTests(unittest.TestCase):
    def test_missing(self):
        for conjunction in ('and', 'or'):
            self.assertEqual(len(list(candidates('a, b ' + conjunction + ' c'))), 1)

    def test_correct(self):
        for text in ('a', 'a' + ' and b', 'a, b, and c', 'a, b, or c'):
            self.assertEqual(list(candidates(text)), [])

    def test_lines(self):
        self.assertEqual(list(candidates('hello\na, b ' + 'and c'))[0][0], 2)


if __name__ == '__main__':
    unittest.main()
