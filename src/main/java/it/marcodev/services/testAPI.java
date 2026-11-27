package it.marcodev.services;

import jakarta.ws.rs.*;
import jakarta.ws.rs.core.MediaType;
import jakarta.ws.rs.core.Response;

@Path("/hello")
public class testAPI {

    @GET
    @Produces(MediaType.APPLICATION_JSON)
    public Response hello() {
        return Response.ok(
                "{\"message\":\"Ciao! Jakarta REST funziona!\"}"
        ).build();
    }

    @GET
    @Path("/{nome}")
    @Produces(MediaType.APPLICATION_JSON)
    public Response helloNome(@PathParam("nome") String nome) {
        String json = "{\"message\":\"Ciao " + nome + "!\"}";

        return Response.ok(json).build();
    }
}