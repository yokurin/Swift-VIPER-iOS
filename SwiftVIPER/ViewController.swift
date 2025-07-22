//
//  ViewController.swift
//  SwiftVIPER
//
//  Created by Tsubasa Hayashi on 2018/11/10.
//  Copyright © 2018 Tsubasa Hayashi. All rights reserved.
//

import UIKit

final class ViewController: UIViewController {
    
    
    @IBOutlet weak var pushListScreenBtn: UIButton!
    @IBOutlet weak var presentListScreenBtn: UIButton!
    
    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        navigationController?.setNavigationBarHidden(false, animated: false)
        navigationController?.navigationBar.prefersLargeTitles = false

        if navigationItem.titleView == nil {
            let titleLabel = UILabel()
            titleLabel.text = "SwiftVIPER"
            titleLabel.font = UIFont.systemFont(ofSize: 20, weight: .semibold)
            titleLabel.textColor = .white
            titleLabel.textAlignment = .center
            titleLabel.adjustsFontSizeToFitWidth = true
            titleLabel.accessibilityTraits = .header
            titleLabel.sizeToFit()

            navigationItem.titleView = titleLabel
        }
        
        configureUI()
    }

    override func viewWillDisappear(_ animated: Bool) {
        super.viewWillDisappear(animated)
        navigationController?.setNavigationBarHidden(false, animated: false)
    }

    @IBAction func pushListScreenAction(_ sender: Any) {
        ListRouterInput().push(from: self, entryEntity: ListEntryEntity(language: "Swift"))
    }

    @IBAction func presentListScreenAction(_ sender: Any) {
        ListRouterInput().present(from: self, entryEntity: ListEntryEntity(language: "Swift"))
    }
    
    private func configureUI() {
        let buttons = [pushListScreenBtn, presentListScreenBtn]

        for button in buttons {
            button?.layer.cornerRadius = 8
            button?.clipsToBounds = true
        }
    }

}

extension ViewController: Viewable {}
