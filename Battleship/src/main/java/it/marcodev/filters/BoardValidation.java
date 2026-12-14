package it.marcodev.filters;

import java.util.EnumSet;
import java.util.Set;

import it.marcodev.enums.shipEnums.GameShips;
import it.marcodev.models.Hit;
import it.marcodev.models.Ship;

public class BoardValidation
{

    private static final BoardValidation INSTANCE = new BoardValidation();

    public static final int GRID_SIZE = 10;

    private BoardValidation() {}

    public static BoardValidation getInstance()
    {
        return INSTANCE;
    }

    //Controlla che la flotta sia valida. Se non lo e' lancia IllegalArgumentException (da trasformare in 400)
    public synchronized void validate(Ship[] ships)
    {
        if (ships == null || ships.length != GameShips.values().length)
            throw new IllegalArgumentException("Exactly " + GameShips.values().length + " ships are required");

        boolean[][] occupied = new boolean[GRID_SIZE][GRID_SIZE];   //griglia temporanea, vive solo in questo metodo
        Set<GameShips> types = EnumSet.noneOf(GameShips.class);

        for (Ship ship : ships)
        {
            if (ship == null)
                throw new IllegalArgumentException("Invalid ship");

            if (!types.add(ship.getType()))
                throw new IllegalArgumentException("Duplicate ship type: " + ship.getType());

            //prima dei bordi, cosi' l'indice della griglia e' sempre valido
            if (!fitsInGrid(ship))
                throw new IllegalArgumentException(ship.getType() + " is out of the grid");

            for (int i = 0; i < ship.getLength(); i++)
            {
                int x = ship.cellX(i);
                int y = ship.cellY(i);

                if (occupied[x][y])
                    throw new IllegalArgumentException(
                            ship.getType() + " overlaps another ship at (" + x + "," + y + ")");

                occupied[x][y] = true;
            }
        }
    }

    //La nave sta dentro la griglia? (prima e ultima cella)
    private boolean fitsInGrid(Ship ship)
    {
        Hit start = ship.getStart();
        int last = ship.getLength() - 1;

        return start.getX() >= 0 && start.getY() >= 0
                && ship.cellX(last) < GRID_SIZE && ship.cellY(last) < GRID_SIZE;
    }
}