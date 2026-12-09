import { fireEvent, render, screen } from "@testing-library/react";
import { describe, expect, it } from "vitest";
import App from "./App";

describe("painel administrativo CELEBRAH", () => {
  it("exibe claramente que é uma prévia sem dados conectados", () => {
    render(<App />);
    expect(screen.getByText("Prévia de desenvolvimento")).toBeInTheDocument();
    expect(screen.getByText("Nenhum dado real conectado")).toBeInTheDocument();
  });

  it("permite navegar entre as áreas sem simular operações", () => {
    render(<App />);
    fireEvent.click(screen.getByRole("button", { name: /Clientes/ }));
    expect(screen.getByRole("heading", { name: "Clientes" })).toBeInTheDocument();
    expect(screen.getByText("Módulo ainda não conectado")).toBeInTheDocument();
  });
});
