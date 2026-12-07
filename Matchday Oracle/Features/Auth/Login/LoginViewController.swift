//
//  ViewController.swift
//  Matchday Oracle
//
//  Created by Magd on 03/12/2026.
//

import UIKit

class LoginViewController: UIViewController {
    
    //MARK: - Navigation callback
    private let onSignIn: ()-> Void
    
    init(onSignIn: @escaping ()-> Void) {
        self.onSignIn = onSignIn
        super.init(nibName: nil, bundle: nil)
    }
    
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }
    
    // MARK: - Navigation bar

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        navigationController?.setNavigationBarHidden(true, animated: animated)
        // Login has its own big title, so no bar here…
    }

    override func viewWillDisappear(_ animated: Bool) {
        super.viewWillDisappear(animated)
        navigationController?.setNavigationBarHidden(false, animated: animated)
        // …but the pushed screens get one, with a back button and swipe-to-go-back.
    }
    // MARK: - services
    
     private let auth = AuthService()
    
    // MARK: - views
    private let titleLabel = UILabel()
    private let emailField = MOTextField(label: "Email", placeholder: "you@example.com",kind: .email)
    private let passwordField = MOTextField(label: "Password", placeholder: "your password",kind: .password)

    // lazy so the closures can use self; [weak self] so the button doesn't keep the screen alive
    private lazy var signInButton = MOButton("Sign in") { [weak self] in
        self?.signIn()
    }
    
    private lazy var forgotButton = MOButton("Forgot password?", style: .link) { [weak self] in
        self?.showForgotPassword()
    }
    
    private lazy var createButton = MOButton("Create account", style: .subtle) { [weak self] in
        self?.showCreateAccount()
    }
    
    private let scrollView = UIScrollView()
    private let stack = UIStackView()
    
    // MARK: - lifecycle
    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .app(.surface)
        configureViews()
        layoutViews()
        configureKeyBoard()
        configureValidation()
    }
    
    private func configureViews(){
        titleLabel.text = "Welocme Back".uppercased()
        titleLabel.font = .systemFont(ofSize: 36, weight: .bold,width: .condensed)
        titleLabel.textColor = .app(.onSurface)
        titleLabel.numberOfLines = 0
        titleLabel.accessibilityTraits = .header
        
        signInButton.loadingTitle = "Signing in…"
    }
    
    private func layoutViews(){
        stack.axis = .vertical
                stack.spacing = Spacing.md
        
                // Adds each view to the stack in this order. `forEach(stack.addArrangedSubview)` passes the method itself,
               // so it's the same as calling `stack.addArrangedSubview(view)` for each view.
                [titleLabel, emailField, passwordField, signInButton, forgotButton, createButton]
                    .forEach(stack.addArrangedSubview)
                // 24 pt under the title instead of 12
                stack.setCustomSpacing(Spacing.section, after: titleLabel)
                stack.setCustomSpacing(Spacing.section, after: passwordField)
                stack.setCustomSpacing(0, after: forgotButton)

                scrollView.keyboardDismissMode = .interactive
                scrollView.alwaysBounceVertical = true

                scrollView.translatesAutoresizingMaskIntoConstraints = false
                stack.translatesAutoresizingMaskIntoConstraints = false
                view.addSubview(scrollView)
                scrollView.addSubview(stack)
        
        NSLayoutConstraint.activate([
                    scrollView.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor),
                    scrollView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
                    scrollView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
                    scrollView.bottomAnchor.constraint(equalTo: view.keyboardLayoutGuide.topAnchor),

                    stack.topAnchor.constraint(equalTo: scrollView.contentLayoutGuide.topAnchor, constant: Spacing.section),
                    stack.bottomAnchor.constraint(equalTo: scrollView.contentLayoutGuide.bottomAnchor, constant: -Spacing.section),
                    stack.leadingAnchor.constraint(equalTo: scrollView.frameLayoutGuide.leadingAnchor, constant: Spacing.pageMargin),
                    stack.trailingAnchor.constraint(equalTo: scrollView.frameLayoutGuide.trailingAnchor, constant: -Spacing.pageMargin),
                ])

    }
    
    private func configureKeyBoard(){
        emailField.textField.returnKeyType = .next
        emailField.textField.addAction(UIAction { [weak self] _ in
            self?.passwordField.becomeFirstResponder()
        },for : .editingDidEndOnExit)
        
        passwordField.textField.returnKeyType = .go
        
        passwordField.textField.addAction(UIAction { [weak self] _ in
            self?.signIn()
        },for:.editingDidEndOnExit)
    }
    
    
    private func configureValidation() {
        for field in [emailField, passwordField] {
            field.onChange = { [weak self , weak field] _ in
                
                // user is fixing input hide error message
                field?.errorMessage = nil
                
                // recheck weather the form is valid
                self?.updateSignInButton()
            
            }
        }
        updateSignInButton()
    }
    
    // MARK : validation
    
    private var email: String {
            emailField.text.trimmingCharacters(in: .whitespaces)
        }
    
    
    private var isFormValid: Bool {
            email.contains("@") && email.contains(".") && !passwordField.text.isEmpty
        }
    
    private func updateSignInButton() {
            signInButton.isEnabled = isFormValid
        }
    
    // Mark: - Actions
    
    private func signIn() {
        guard isFormValid, !signInButton.isLoading else { return }
        // hides keyboard
        view.endEditing(true)
        // spinner + signing in
        signInButton.isLoading = true
        Task{
            defer { signInButton.isLoading = false }
            do {
                _ = try await auth.signIn(email: email, password: passwordField.text)
                
                
                showMain()
            }catch let error as APIError {
                show(error)
            } catch {
                passwordField.errorMessage = error.localizedDescription
            }
            
        }
    }
    
    private func show(_ error: APIError) {
           switch error.code {
           // Match on the stable `code`, not the message. Messages can change wording, but codes don't.

           case "invalid_credentials":
               passwordField.errorMessage = "Wrong email or password."
               // Don't say which one was wrong. That would tell an attacker whether an email has an account.

           case "email_not_verified":
               // next: push the Confirm Email screen with `email`
               emailField.errorMessage = error.message
               // For now, show the server's message ("Confirm your email with the code we sent").

           default:
               passwordField.errorMessage = error.message
               // Any code you haven't handled yet: show the server's readable message rather than nothing.
           }
       }
    
        private func showMain() {
            onSignIn()
        }
    
        private func showForgotPassword() {
            navigationController?.pushViewController(ForgotPasswordViewController(), animated: true)
        }

        private func showCreateAccount() {
            navigationController?.pushViewController(SignUpViewController(), animated: true)
        }

}

