package it.marcodev.dto.requestDTO;

public class CreateShipPlacementRequest
{
    //controllare se è null, o se non sono 5 navi diverse
    private CreateShipRequest[] ships;

    public CreateShipPlacementRequest(){}

    public CreateShipRequest[] getShips(){return ships;}
    public void setShips(CreateShipRequest[] ships){this.ships = ships;}

}