#!/usr/bin/env python3
"""
Test trained RHEL/Bash LLM with sample questions
"""

import torch
from transformers import AutoTokenizer, AutoModelForCausalLM
from pathlib import Path
from model_config import TRAINING_CONFIG

class RHELBashLLM:
    def __init__(self, model_path=None):
        """Initialize the LLM"""
        if model_path is None:
            model_path = TRAINING_CONFIG["output_dir"]

        model_path = Path(model_path)

        if not model_path.exists():
            raise FileNotFoundError(
                f"Model not found at {model_path}\n"
                "Please train the model first: python train_model.py"
            )

        print(f"Loading model from: {model_path}")

        self.tokenizer = AutoTokenizer.from_pretrained(model_path)
        self.model = AutoModelForCausalLM.from_pretrained(
            model_path,
            torch_dtype=torch.float16 if torch.cuda.is_available() else torch.float32,
            device_map="auto" if torch.cuda.is_available() else None,
        )

        if not torch.cuda.is_available():
            self.model = self.model.to("cpu")

        self.model.eval()

        print(f"✓ Model loaded")
        print(f"  Device: {next(self.model.parameters()).device}")

    def generate(self, prompt, max_length=200, temperature=0.7, top_p=0.95):
        """Generate text from prompt"""

        # Prepare input
        inputs = self.tokenizer.encode(prompt, return_tensors='pt')

        if torch.cuda.is_available():
            inputs = inputs.to('cuda')

        # Generate
        with torch.no_grad():
            outputs = self.model.generate(
                inputs,
                max_length=max_length,
                temperature=temperature,
                top_p=top_p,
                do_sample=True,
                pad_token_id=self.tokenizer.pad_token_id,
                eos_token_id=self.tokenizer.eos_token_id,
            )

        # Decode
        generated_text = self.tokenizer.decode(outputs[0], skip_special_tokens=True)

        return generated_text

    def ask_rhcsa(self, question):
        """Ask RHCSA exam question"""
        prompt = f"Question: {question}\nAnswer:"
        return self.generate(prompt, max_length=150, temperature=0.5)

    def ask_bash(self, task):
        """Ask for bash script"""
        prompt = f"Question: {task}\nAnswer:"
        return self.generate(prompt, max_length=250, temperature=0.7)

def test_rhcsa_questions(llm):
    """Test with RHCSA-specific questions"""
    print("\n" + "=" * 60)
    print("Testing RHCSA Questions")
    print("=" * 60)

    questions = [
        "How do I create an LVM logical volume with 500MB size?",
        "Configure static IP using nmcli",
        "Create a user named john with UID 2000",
        "Enable and start the httpd service",
        "Add port 8080 to the firewall",
    ]

    for i, question in enumerate(questions, 1):
        print(f"\n[Q{i}] {question}")
        print("-" * 60)

        response = llm.ask_rhcsa(question)

        print(response)

def test_bash_questions(llm):
    """Test with bash scripting questions"""
    print("\n" + "=" * 60)
    print("Testing Bash Scripting Questions")
    print("=" * 60)

    tasks = [
        "Write a script to find all .txt files in current directory",
        "Create a loop to process all log files",
        "Check if a file exists before reading it",
    ]

    for i, task in enumerate(tasks, 1):
        print(f"\n[Q{i}] {task}")
        print("-" * 60)

        response = llm.ask_bash(task)

        print(response)

def interactive_mode(llm):
    """Interactive Q&A mode"""
    print("\n" + "=" * 60)
    print("Interactive Mode")
    print("=" * 60)
    print("Type your questions (or 'quit' to exit)")
    print("-" * 60)

    while True:
        try:
            question = input("\n> ")

            if question.lower() in ['quit', 'exit', 'q']:
                break

            if not question.strip():
                continue

            response = llm.ask_rhcsa(question)
            print(f"\n{response}")

        except KeyboardInterrupt:
            print("\n\nExiting...")
            break

def main():
    print("=" * 60)
    print("RHEL/Bash LLM Inference Test")
    print("=" * 60)

    # Load model
    llm = RHELBashLLM()

    # Test RHCSA questions
    test_rhcsa_questions(llm)

    # Test bash questions
    test_bash_questions(llm)

    # Interactive mode
    print("\n\nWould you like to try interactive mode? (y/n): ", end='')
    response = input().strip().lower()

    if response in ['y', 'yes']:
        interactive_mode(llm)

    print("\n" + "=" * 60)
    print("✓ Testing Complete!")
    print("=" * 60)

if __name__ == "__main__":
    main()
