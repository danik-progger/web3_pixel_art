// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

contract PixelCanvas {
    uint256 public constant SIZE = 16;
    uint256 public constant TOTAL_PIXELS = SIZE * SIZE;

    mapping(uint256 => uint256) public canvas;

    event PixelChanged(
        address indexed painter,
        uint256 indexed index,
        uint256 color
    );

    function setPixel(uint256 index, uint256 color) external {
        require(index < TOTAL_PIXELS, "Index out of bounds");
        require(color <= 0xFFFFFF, "Invalid color");
        canvas[index] = color;
        emit PixelChanged(msg.sender, index, color);
    }

    function getPixel(uint256 index) external view returns (uint256) {
        require(index < TOTAL_PIXELS, "Index out of bounds");
        return canvas[index];
    }

    function getCanvas() external view returns (uint256[TOTAL_PIXELS] memory) {
        uint256[TOTAL_PIXELS] memory result;
        for (uint256 i = 0; i < TOTAL_PIXELS; i++) {
            result[i] = canvas[i];
        }
        return result;
    }

    function getCanvasSlice(
        uint256 offset,
        uint256 length
    ) external view returns (uint256[] memory) {
        require(offset + length <= TOTAL_PIXELS, "Slice out of bounds");
        uint256[] memory result = new uint256[](length);
        for (uint256 i = 0; i < length; i++) {
            result[i] = canvas[offset + i];
        }
        return result;
    }
}
