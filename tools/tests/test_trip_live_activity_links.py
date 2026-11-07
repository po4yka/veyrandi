"""The trip Live Activity opens its trip from each presentation.

ActivityKit takes the Lock Screen link and the Dynamic Island link from two separate
`widgetURL` modifiers. No test target hosts the widget extension, so this test reads
the configuration source.
"""
import pathlib
import re
import unittest

ROOT = pathlib.Path(__file__).resolve().parents[2]
SOURCE = ROOT / 'Widgets/TripLiveActivity.swift'


class TripLiveActivityLinkTests(unittest.TestCase):
    def setUp(self):
        text = SOURCE.read_text()
        start = text.index('ActivityConfiguration(for: TripActivityAttributes.self)')
        island = text.index('} dynamicIsland:', start)
        end = text.index('struct TripActivityModel', island)
        self.lock_screen = text[start:island]
        self.dynamic_island = text[island:end]

    def test_lock_screen_banner_opens_the_trip(self):
        self.assertRegex(self.lock_screen, r'\.widgetURL\(\s*TripActivityModel\(context\)\.link\.url\s*\)|'
                         r'\.widgetURL\(\s*model\.link\.url\s*\)')

    def test_dynamic_island_opens_the_trip(self):
        self.assertRegex(self.dynamic_island, r'\.widgetURL\(\s*model\.link\.url\s*\)')

    def test_link_is_the_trip_of_the_activity(self):
        self.assertTrue(re.search(
            r'link = \.trip\(spaceID: context\.attributes\.spaceID, tripID: context\.attributes\.tripID\)',
            SOURCE.read_text()))


if __name__ == '__main__':
    unittest.main()
