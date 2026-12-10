package it.marcodev.dto;

import java.util.ArrayList;

public class CreateShipPlacementRequest
{
    //controllare se è null, o se non sono 5 navi diverse
    private ArrayList<CreateShipRequest> ships;

    public CreateShipPlacementRequest(){}

    public ArrayList<CreateShipRequest> getShips(){return ships;}
    public void setShips(ArrayList<CreateShipRequest> ships){this.ships = ships;}

}