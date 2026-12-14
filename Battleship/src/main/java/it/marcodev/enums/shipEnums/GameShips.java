package it.marcodev.enums.shipEnums;

public enum GameShips
{
    CARRIER(5),
    BATTLESHIP(4),
    CRUISER(3),
    SUBMARINE(3),
    DESTROYER(2);

    private final int length;

    private GameShips(int length) {
        this.length = length;
    }

    public int getLength(){return length;}
    
}
