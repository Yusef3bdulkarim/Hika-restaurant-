"""Tests for the mask checks. Run: py -m unittest discover -s tool/hika_photo"""

import unittest

import numpy as np

from hika_photo import check_mask

SURFACE = (200, 200, 195)
FOOD = (190, 90, 40)


def _photo(product_rect, product_color=FOOD):
    rgb = np.full((100, 100, 3), SURFACE, dtype=np.uint8)
    m = np.zeros((100, 100), dtype=np.uint8)
    y0, y1, x0, x1 = product_rect
    rgb[y0:y1, x0:x1] = product_color
    m[y0:y1, x0:x1] = 255
    return rgb, m


class CheckMaskTest(unittest.TestCase):
    def test_should_return_surface_color_when_product_differs_from_surface(self):
        rgb, m = _photo((20, 80, 20, 80))

        surface = check_mask(rgb, m)

        np.testing.assert_array_equal(surface, np.array(SURFACE, dtype=np.float32))

    def test_should_raise_when_cut_area_has_surface_color(self):
        # Blank photo: the model invents a blob that is just surface.
        rgb, m = _photo((20, 80, 20, 80), product_color=SURFACE)

        with self.assertRaisesRegex(ValueError, "surface color"):
            check_mask(rgb, m)

    def test_should_raise_when_mask_covers_less_than_min_coverage(self):
        rgb, m = _photo((0, 5, 0, 100))  # 5 %

        with self.assertRaisesRegex(ValueError, "mask covers"):
            check_mask(rgb, m)

    def test_should_raise_when_mask_has_no_solid_area(self):
        rgb = np.full((100, 100, 3), SURFACE, dtype=np.uint8)
        m = np.full((100, 100), 100, dtype=np.uint8)  # soft everywhere, nothing above 127
        m[:10] = 0

        with self.assertRaisesRegex(ValueError, "no solid area"):
            check_mask(rgb, m)

    def test_should_return_none_when_too_little_surface_is_visible(self):
        rgb, m = _photo((0, 100, 0, 97))  # 3 % surface

        self.assertIsNone(check_mask(rgb, m))


if __name__ == "__main__":
    unittest.main()
