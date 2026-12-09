import { fireEvent, render, screen } from "@testing-library/react";
import { afterEach, describe, expect, it } from "vitest";
import App from "./App";

afterEach(() => {
  window.history.replaceState({}, "", "/");
});

describe("acesso administrativo CELEBRAH", () => {
  it("não permite cadastro ou login enquanto a conexão segura não existe", () => {
    render(<App />);
    expect(screen.getByRole("heading", { name: "Acesse sua conta" })).toBeInTheDocument();
    expect(screen.getByText("Integração ainda não configurada")).toBeInTheDocument();
    expect(screen.getByRole("button", { name: "Entrar" })).toBeDisabled();
  });

  it("apresenta o formulário de criação de conta sem simular um cadastro", () => {
    render(<App />);
    fireEvent.click(screen.getByRole("button", { name: "Criar conta" }));
    expect(screen.getByRole("heading", { name: "Crie sua conta" })).toBeInTheDocument();
    expect(screen.getByLabelText("Confirme a senha")).toBeInTheDocument();
    expect(screen.getByText("Cadastro interno de desenvolvimento")).toBeInTheDocument();
    expect(screen.getByRole("button", { name: "Criar conta" })).toBeDisabled();
  });

  it("mantém a prévia visual isolada e explicitamente identificada", () => {
    window.history.replaceState({}, "", "/?preview=1");
    render(<App />);
    expect(screen.getByText("Prévia de desenvolvimento")).toBeInTheDocument();
    expect(screen.getByText("PRÉVIA VISUAL")).toBeInTheDocument();
    fireEvent.click(screen.getByRole("button", { name: /Clientes/ }));
    expect(screen.getByRole("heading", { level: 1, name: "Clientes" })).toBeInTheDocument();
    expect(screen.getByText("Módulo ainda não conectado")).toBeInTheDocument();
  });
});
