Contributing to gpa_mobile_app
=============================

Thank you for helping improve this project. Please follow these guidelines:

- Fork the repository and create a feature branch: `feature/my-feature`.
- Keep changes small and focused. One logical change per PR.
- Run static analysis before opening a PR:
  ```bash
  flutter analyze
  dart format .
  ```
- Add tests for new logic where possible (calculation functions live in `lib/calculators/`).
- Use clear commit messages and include a description in the PR.

Code style
- Prefer explicit types and descriptive variable names.
- Avoid using `BuildContext` across async gaps unless you check `mounted`.

Testing & CI
- Ensure `flutter analyze` returns no issues before requesting review.

Maintainer contact
- Open issues or PRs on the repository. For urgent fixes, contact the maintainer via email in the README.
